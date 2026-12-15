-- This is a lua style which is compiled into osm2pgsql.
-- Use with --style builtin:quick-tables

local tables = {}

tables.points = osm2pgsql.define_node_table(osm2pgsql.properties.prefix .. '_point', {
    { column = 'tags', type = 'hstore', not_null = true },
    { column = 'geom', type = 'point', not_null = true },
})

tables.lines = osm2pgsql.define_area_table(osm2pgsql.properties.prefix .. '_line', {
    { column = 'tags', type = 'hstore', not_null = true },
    { column = 'geom', type = 'geometry', not_null = true },
})

tables.polygons = osm2pgsql.define_area_table(osm2pgsql.properties.prefix .. '_polygon', {
    { column = 'tags', type = 'hstore', not_null = true },
    { column = 'geom', type = 'geometry', not_null = true },
})

function osm2pgsql.process_node(object)
    if next(object.tags) == nil then
        return
    end

    tables.points:insert({
        tags = object.tags,
        geom = object:as_point()
    })
end

function osm2pgsql.process_way(object)
    if next(object.tags) == nil then
        return
    end

    local geom = object:as_polygon()

    if not geom:is_null() then
        tables.polygons:insert({
            tags = object.tags,
            geom = geom
        })
    elseif object.tags.area ~= 'yes' then
        tables.lines:insert({
            tags = object.tags,
            geom = object:as_linestring()
        })
    end
end

function osm2pgsql.process_relation(object)
    local relation_type = object:grab_tag('type')

    if next(object.tags) == nil then
        return
    end

    if relation_type == 'route' then
        tables.lines:insert({
            tags = object.tags,
            geom = object:as_multilinestring()
        })
        return
    end

    if relation_type == 'boundary' or relation_type == 'multipolygon' then
        tables.polygons:insert({
            tags = object.tags,
            geom = object:as_multipolygon()
        })
    end
end
