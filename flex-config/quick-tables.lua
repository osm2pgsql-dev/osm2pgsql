-- This is a lua style which is compiled into osm2pgsql.
-- Use with --style builtin:quick-tables

local table_types = {
    point = { type = 'node', geom = 'point' },
    line = { type = 'way', geom = 'linestring' },
    polygon = { type = 'area', geom = 'geometry' },
    route = { type = 'relation', geom = 'multilinestring' },
    boundary = { type = 'relation', geom = 'multipolygon' }
}

local tables = {}

for name, prop in pairs(table_types) do
    tables[name] = osm2pgsql.define_table{
        name = osm2pgsql.properties.prefix .. '_' .. name,
        ids = { type = prop.type, id_column = prop.type .. '_id' },
        columns = {
            { column = 'tags', type = 'hstore', not_null = true },
            { column = 'geom', type = prop.geom, not_null = true }
        }
    }
end

function osm2pgsql.process_node(object)
    tables.point:insert({
        tags = object.tags,
        geom = object:as_point()
    })
end

function osm2pgsql.process_way(object)
    local geom = object:as_polygon()

    if not geom:is_null() then
        tables.polygon:insert{
            tags = object.tags,
            geom = geom
        }
    elseif object.tags.area ~= 'yes' then
        tables.line:insert{
            tags = object.tags,
            geom = object:as_linestring()
        }
    end
end

function osm2pgsql.process_relation(object)
    local relation_type = object.tags.type

    if relation_type == 'route' then
        tables.route:insert{
            tags = object.tags,
            geom = object:as_multilinestring()
        }
    elseif relation_type == 'boundary' then
        tables.boundary:insert{
            tags = object.tags,
            geom = object:as_multipolygon()
        }
    elseif relation_type == 'multipolygon' then
        tables.polygon:insert{
            tags = object.tags,
            geom = object:as_multipolygon()
        }
    end
end
