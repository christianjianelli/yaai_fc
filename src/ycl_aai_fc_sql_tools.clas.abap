CLASS ycl_aai_fc_sql_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    METHODS constructor.

    " SQL text is not supported in any parameter, see YCL_AAI_FC_SQL_EXECUTOR.
    "
    " i_where_clause: JSON list of conditions, combined with AND
    "   [{"field":"F1","operator":"=","value":"A"},
    "    {"field":"F2","operator":"IN","value":["B","C"]}]
    " i_values and i_fieldlist of the update: JSON object
    "   {"F1":"A","F2":10.5}
    " i_fieldlist of the query: field names separated by comma or *

    METHODS execute_sql_query
      IMPORTING
                i_database_table  TYPE yde_aai_fc_database_table
                i_fieldlist       TYPE string
                i_where_clause    TYPE string
      RETURNING VALUE(r_response) TYPE string.

    METHODS execute_sql_insert
      IMPORTING
                i_database_table  TYPE yde_aai_fc_database_table
                i_values          TYPE string
      RETURNING VALUE(r_response) TYPE string.

    METHODS execute_sql_update
      IMPORTING
                i_database_table  TYPE yde_aai_fc_database_table
                i_fieldlist       TYPE string
                i_where_clause    TYPE string
      RETURNING VALUE(r_response) TYPE string.

    METHODS execute_sql_delete
      IMPORTING
                i_database_table  TYPE yde_aai_fc_database_table
                i_where_clause    TYPE string
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " Whitelist, authorization, validation and escaping are handled there
    DATA _o_sql_executor TYPE REF TO ycl_aai_fc_sql_executor.

    METHODS _get_response
      IMPORTING
                i_result          TYPE ycl_aai_fc_sql_executor=>ty_result
      RETURNING VALUE(r_response) TYPE string.

ENDCLASS.


CLASS ycl_aai_fc_sql_tools IMPLEMENTATION.

  METHOD constructor.

    me->_o_sql_executor = NEW #( 'YAAI_FC_SQL' ).

  ENDMETHOD.

  METHOD execute_sql_query.

    r_response = me->_get_response( me->_o_sql_executor->query( i_table      = i_database_table
                                                                i_fieldlist  = i_fieldlist
                                                                i_conditions = i_where_clause ) ).

  ENDMETHOD.

  METHOD execute_sql_insert.

    r_response = me->_get_response( me->_o_sql_executor->insert( i_table  = i_database_table
                                                                 i_values = i_values ) ).

  ENDMETHOD.

  METHOD execute_sql_update.

    r_response = me->_get_response( me->_o_sql_executor->update( i_table      = i_database_table
                                                                 i_values     = i_fieldlist
                                                                 i_conditions = i_where_clause ) ).

  ENDMETHOD.

  METHOD execute_sql_delete.

    r_response = me->_get_response( me->_o_sql_executor->delete( i_table      = i_database_table
                                                                 i_conditions = i_where_clause ) ).

  ENDMETHOD.

  METHOD _get_response.

    IF i_result-status = ycl_aai_fc_sql_executor=>mc_status_ok.
      r_response = i_result-text.
    ELSE.
      r_response = |Error. { i_result-text }|.
    ENDIF.

  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.

    DATA l_response TYPE string.

    DATA(l_query) = abap_true.

    CASE abap_true.

      WHEN l_query.

        me->execute_sql_query(
          EXPORTING
            i_database_table = 'YAAI_API'
            i_fieldlist      = 'ID, BASE_URL'
            i_where_clause   = '[{"field":"ID","operator":"<>","value":""}]'
          RECEIVING
            r_response       = l_response
        ).

    ENDCASE.

    IF l_response IS NOT INITIAL.

      out->write( l_response ).

    ENDIF.

  ENDMETHOD.

ENDCLASS.

