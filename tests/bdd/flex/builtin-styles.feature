Feature: Builtin styles for the flex backend

    Scenario: Builtin empty style
        Given the input file 'liechtenstein-2013-08-03.osm.pbf'
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:empty |
        Then there are no tables planet_osm_point, planet_osm_line, planet_osm_polygon
        And table planet_osm_nodes contains
            | id    | lat       | lon      | tags!json |
            | 65679 | 471132765 | 96030307 | {"amenity": "bench"} |
        And table planet_osm_ways contains
            | id  | nodes!json                      | tags!json           |
            | 182 | [2164,2159,2158,2165,2166,2164] | {"building": "yes"} |
        And table planet_osm_rels contains
            | id | members!json                                  | tags!json                |
            | 99 | [{"ref": 3419, "role": "outer", "type": "W"}] | {"type": "multipolygon"} |

        Given the OSM data
            """
            n999 x7.892627 y46.5587058
            w998 Nn2164,n2159,n2158 Tbarrier=fence
            r1001 Ttype=multipolygon
            """
        When running osm2pgsql flex with parameters
            | -s | -a |
        Then table planet_osm_nodes contains
            | id  | lat       | lon      | tags!json |
            | 999 | 465587058 | 78926270 | NULL |
        And table planet_osm_ways contains
            | id  | nodes!json                      | tags!json           |
            | 998 | [2164,2159,2158] | {"barrier": "fence"} |
        And table planet_osm_rels contains
            | id   | members!json | tags!json                |
            | 1001 | []           | {"type": "multipolygon"} |


    Scenario: Builtin quick-tables style
        Given the grid
            | 1 | 2 |   |   |
            | 4 | 3 |   |   |
            |   |   | 9 |   |
            | 7 |   |   | 8 |
        And the OSM data
            """
            n9 Tamenity=post_box
            w1 Tleisure=garden Nn1,n2,n3,n4,n1
            w2 Thighway=road Nn7,n8
            w3 Tarea=yes Nn7,n8
            w4 Tarea=no Nn7,n8
            r11 Ttype=route Mw2@
            r12 Ttype=boundary Mw1@
            r13 Ttype=multipolygon Mw1@
            """
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:quick-tables |
        Then table planet_osm_point contains exactly
            | node_id |
            | 9       |
        And table planet_osm_line contains exactly
            | way_id |
            | 2      |
            | 4      |
        And table planet_osm_polygon contains exactly
            | area_id |
            | 1       |
            | -13     |
        And table planet_osm_route contains exactly
            | relation_id |
            | 11          |
        And table planet_osm_boundary contains exactly
            | relation_id |
            | 12          |

        Given the OSM data
            """
            n42 Tnote=something x34 y67
            """
        When running osm2pgsql flex with parameters
           | -s | -a |
        Then table planet_osm_point contains exactly
            | node_id |
            | 9       |
            | 42      |


    Scenario: Builtin non-existant style
        Given the input file 'liechtenstein-2013-08-03.osm.pbf'
        When running osm2pgsql flex with parameters
            | -s | -S | builtin:foo |
        Then execution fails
        And the error output contains
            """
            File does not exist: builtin:foo
            """
