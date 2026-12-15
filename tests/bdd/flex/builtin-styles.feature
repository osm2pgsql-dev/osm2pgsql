Feature: Builtin styles for the flex backend

    Scenario: Builtin empty style
        Given the input file 'liechtenstein-2013-08-03.osm.pbf'
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:empty |
        Then there are tables planet_osm_nodes, planet_osm_ways, planet_osm_rels
        And there are no tables planet_osm_point, planet_osm_line, planet_osm_polygon

    Scenario: Builtin quick-tables style
        Given the input file 'liechtenstein-2013-08-03.osm.pbf'
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:quick-tables |
        Then there are tables planet_osm_nodes, planet_osm_ways, planet_osm_rels
        And there are tables planet_osm_point, planet_osm_line, planet_osm_polygon

    Scenario: Builtin non-existant style
        Given the input file 'liechtenstein-2013-08-03.osm.pbf'
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:foo |
        Then execution fails
        And the error output contains
            """
            File does not exist: builtin:foo
            """
