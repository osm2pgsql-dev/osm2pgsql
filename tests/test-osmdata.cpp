/**
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * This file is part of osm2pgsql (https://osm2pgsql.org/).
 *
 * Copyright (C) 2006-2026 by the osm2pgsql developer community.
 * For a full list of authors see the git log.
 */

#include <catch.hpp>

#include <atomic>
#include <chrono>
#include <cstdint>
#include <memory>
#include <stdexcept>
#include <thread>

#include "middle-ram.hpp"
#include "osmdata.hpp"
#include "output-null.hpp"
#include "thread-pool.hpp"

#include "common-options.hpp"

namespace {

enum class fail_in : uint8_t
{
    nowhere,
    output_stop,
    middle_stop,
    middle_wait
};

class test_middle_t : public middle_ram_t
{
public:
    test_middle_t(std::shared_ptr<thread_pool_t> const &pool,
                  options_t const &options, fail_in fail)
    : middle_ram_t(pool, &options), m_fail(fail)
    {
    }

    void stop() override
    {
        middle_ram_t::stop();
        if (m_fail == fail_in::middle_stop) {
            throw std::runtime_error{"middle stop"};
        }
    }

    void wait() override
    {
        if (m_fail == fail_in::middle_wait) {
            throw std::runtime_error{"middle wait"};
        }
    }

private:
    fail_in m_fail;
};

// An output which needs some time for its postprocessing in the thread pool.
class test_output_t : public output_null_t
{
public:
    test_output_t(std::shared_ptr<middle_query_t> const &mid,
                  std::shared_ptr<thread_pool_t> const &pool,
                  options_t const &options, fail_in fail,
                  std::atomic<bool> *task_done)
    : output_null_t(mid, pool, options), m_fail(fail), m_task_done(task_done)
    {
    }

    void stop() override
    {
        m_result.set(thread_pool().submit([task_done = m_task_done]() {
            std::this_thread::sleep_for(std::chrono::milliseconds{100});
            *task_done = true;
        }));
        if (m_fail == fail_in::output_stop) {
            throw std::runtime_error{"output stop"};
        }
    }

    void wait() override { m_result.wait(); }

private:
    task_result_t m_result;
    fail_in m_fail;
    std::atomic<bool> *m_task_done;
};

} // anonymous namespace

TEST_CASE("osmdata: always wait for running tasks before leaving stop()",
          "[NoDB]")
{
    options_t const options = testing::opt_t();

    auto const fail = GENERATE(fail_in::nowhere, fail_in::output_stop,
                               fail_in::middle_stop, fail_in::middle_wait);

    std::atomic<bool> task_done{false};

    auto const pool = std::make_shared<thread_pool_t>(1U);
    auto const middle = std::make_shared<test_middle_t>(pool, options, fail);
    middle->start();
    auto const output = std::make_shared<test_output_t>(
        middle->get_query_instance(), pool, options, fail, &task_done);

    osmdata_t osmdata{middle, output, options};
    osmdata.after_nodes();
    osmdata.after_ways();
    osmdata.after_relations();

    switch (fail) {
    case fail_in::nowhere:
        REQUIRE_NOTHROW(osmdata.stop());
        break;
    case fail_in::output_stop:
        REQUIRE_THROWS_WITH(osmdata.stop(), "output stop");
        break;
    case fail_in::middle_stop:
        REQUIRE_THROWS_WITH(osmdata.stop(), "middle stop");
        break;
    case fail_in::middle_wait:
        REQUIRE_THROWS_WITH(osmdata.stop(), "middle wait");
        break;
    }

    REQUIRE(task_done);
}
