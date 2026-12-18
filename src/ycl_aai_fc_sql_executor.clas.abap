CLASS ycl_aai_fc_sql_executor DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  " Executes dynamic SQL on behalf of an AI agent. Raw SQL text is never
  " accepted. Conditions and values are received as JSON, validated against
  " the ABAP Dictionary and escaped.
  "
  " Conditions (combined with AND, all three names are mandatory):
  "   [{"field":"F1","operator":"=","value":"A"},
  "    {"field":"F2","operator":"IN","value":["B","C"]}]
  "
  " Values:
  "   {"F1":"A","F2":10.5}

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_result,
             status TYPE i,
             text   TYPE string,
           END OF ty_result.

    CONSTANTS: mc_status_ok        TYPE i VALUE 200,
               mc_status_invalid   TYPE i VALUE 400,
               mc_status_forbidden TYPE i VALUE 403,
               mc_status_error     TYPE i VALUE 500.

    " The whitelists are the TVARVC selection options
    " <prefix>_READ_WHITELIST, <prefix>_INSERT_WHITELIST,
    " <prefix>_UPDATE_WHITELIST and <prefix>_DELETE_WHITELIST
    METHODS constructor
      IMPORTING
        i_whitelist_prefix TYPE csequence.

    METHODS query
      IMPORTING
                i_table         TYPE csequence
                i_fieldlist     TYPE string
                i_conditions    TYPE string
                i_max_rows      TYPE string OPTIONAL
      RETURNING VALUE(r_result) TYPE ty_result.

    METHODS insert
      IMPORTING
                i_table         TYPE csequence
                i_values        TYPE string
      RETURNING VALUE(r_result) TYPE ty_result.

    METHODS update
      IMPORTING
                i_table         TYPE csequence
                i_values        TYPE string
                i_conditions    TYPE string
      RETURNING VALUE(r_result) TYPE ty_result.

    METHODS delete
      IMPORTING
                i_table         TYPE csequence
                i_conditions    TYPE string
      RETURNING VALUE(r_result) TYPE ty_result.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES ty_operation TYPE c LENGTH 6.

    TYPES: BEGIN OF ty_condition,
             field    TYPE string,
             operator TYPE string,
             value    TYPE REF TO data,
           END OF ty_condition,
           ty_conditions TYPE STANDARD TABLE OF ty_condition WITH DEFAULT KEY,
           BEGIN OF ty_value,
             field TYPE string,
             value TYPE REF TO data,
           END OF ty_value,
           ty_values TYPE STANDARD TABLE OF ty_value WITH DEFAULT KEY,
           ty_fields TYPE STANDARD TABLE OF dfies WITH DEFAULT KEY.

    CONSTANTS: mc_default_rows     TYPE i VALUE 100,
               mc_max_rows         TYPE i VALUE 1000,
               mc_max_changed_rows TYPE i VALUE 100,
               mc_max_literal      TYPE i VALUE 255.

    DATA _whitelist_prefix TYPE string.

    METHODS _is_authorized
      IMPORTING
                i_table             TYPE string
                i_operation         TYPE ty_operation
      RETURNING VALUE(r_authorized) TYPE abap_bool.

    METHODS _get_fields
      IMPORTING
                i_table         TYPE string
      RETURNING VALUE(r_fields) TYPE ty_fields
      RAISING   cx_abap_invalid_value.

    METHODS _get_field
      IMPORTING
                i_field        TYPE string
                i_fields       TYPE ty_fields
      RETURNING VALUE(r_field) TYPE dfies
      RAISING   cx_abap_invalid_value.

    METHODS _parse_conditions
      IMPORTING
                i_json              TYPE string
      RETURNING VALUE(r_conditions) TYPE ty_conditions
      RAISING   cx_abap_invalid_value.

    METHODS _parse_values
      IMPORTING
                i_json          TYPE string
      RETURNING VALUE(r_values) TYPE ty_values
      RAISING   cx_abap_invalid_value.

    METHODS _get_components
      IMPORTING
                i_object            TYPE REF TO data
      RETURNING VALUE(r_components) TYPE ty_values.

    METHODS _get_text
      IMPORTING
                i_value       TYPE REF TO data
                i_name        TYPE csequence
      RETURNING VALUE(r_text) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _build_field_list
      IMPORTING
                i_fieldlist        TYPE string
                i_fields           TYPE ty_fields
      RETURNING VALUE(r_fieldlist) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _create_records
      IMPORTING
                i_table          TYPE string
                i_fieldlist      TYPE string
      RETURNING VALUE(r_records) TYPE REF TO data
      RAISING   cx_abap_invalid_value
                cx_sy_struct_creation
                cx_sy_table_creation.

    METHODS _build_where
      IMPORTING
                i_json         TYPE string
                i_fields       TYPE ty_fields
      RETURNING VALUE(r_where) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _build_in
      IMPORTING
                i_value            TYPE REF TO data
                i_field            TYPE dfies
      RETURNING VALUE(r_condition) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _build_set
      IMPORTING
                i_json       TYPE string
                i_fields     TYPE ty_fields
      RETURNING VALUE(r_set) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _build_literal
      IMPORTING
                i_value          TYPE REF TO data
                i_field          TYPE dfies
                i_is_pattern     TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(r_literal) TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _is_valid_value
      IMPORTING
                i_value        TYPE string
                i_field        TYPE dfies
      RETURNING VALUE(r_valid) TYPE abap_bool.

    METHODS _check_row_count
      IMPORTING
                i_table TYPE string
                i_where TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _raise
      IMPORTING
                i_text TYPE string
      RAISING   cx_abap_invalid_value.

    METHODS _get_forbidden
      RETURNING VALUE(r_result) TYPE ty_result.

ENDCLASS.



CLASS ycl_aai_fc_sql_executor IMPLEMENTATION.

  METHOD constructor.

    me->_whitelist_prefix = i_whitelist_prefix.

  ENDMETHOD.

  METHOD query.

    FIELD-SYMBOLS <lt_records> TYPE STANDARD TABLE.

    DATA lt_records TYPE REF TO data.

    DATA: l_rows      TYPE i,
          l_fetch     TYPE i,
          l_truncated TYPE string VALUE `false`.

    DATA(l_table) = to_upper( condense( i_table ) ).

    IF me->_is_authorized( i_table     = l_table
                           i_operation = 'READ' ) = abap_false.
      r_result = me->_get_forbidden( ).
      RETURN.
    ENDIF.

    TRY.

        DATA(l_max_rows) = condense( i_max_rows ).

        IF l_max_rows IS INITIAL.
          l_rows = mc_default_rows.
        ELSEIF matches( val = l_max_rows regex = '[0-9]{1,6}' ).
          l_rows = l_max_rows.
        ENDIF.

        " 0 would mean 'no limit' in UP TO n ROWS
        IF l_rows < 1 OR l_rows > mc_max_rows.
          me->_raise( |max_rows must be between 1 and { mc_max_rows }.| ).
        ENDIF.

        DATA(lt_fields) = me->_get_fields( l_table ).

        DATA(l_fieldlist) = me->_build_field_list( i_fieldlist = i_fieldlist
                                                   i_fields    = lt_fields ).

        DATA(l_where) = me->_build_where( i_json   = i_conditions
                                          i_fields = lt_fields ).

        lt_records = me->_create_records( i_table     = l_table
                                          i_fieldlist = l_fieldlist ).
        ASSIGN lt_records->* TO <lt_records>.

        " One additional row tells whether the result was truncated
        l_fetch = l_rows + 1.

        SELECT (l_fieldlist)
          FROM (l_table)
          WHERE (l_where)
          INTO CORRESPONDING FIELDS OF TABLE @<lt_records>
          UP TO @l_fetch ROWS.

        IF lines( <lt_records> ) > l_rows.
          DELETE <lt_records> INDEX l_fetch.
          l_truncated = `true`.
        ENDIF.

        DATA(l_records) = /ui2/cl_json=>serialize( data = <lt_records> ).

        r_result-status = mc_status_ok.
        r_result-text = `{"records":` && l_records && `,"truncated":` && l_truncated && `}`.

      CATCH cx_abap_invalid_value INTO DATA(lo_invalid).
        r_result = VALUE #( status = mc_status_invalid text = lo_invalid->value ).

      CATCH cx_root.
        r_result = VALUE #( status = mc_status_error text = `Tool execution failed.` ).

    ENDTRY.

  ENDMETHOD.

  METHOD insert.

    FIELD-SYMBOLS: <ls_record> TYPE any,
                   <l_value>   TYPE any.

    DATA ls_record TYPE REF TO data.

    DATA(l_table) = to_upper( condense( i_table ) ).

    IF me->_is_authorized( i_table     = l_table
                           i_operation = 'INSERT' ) = abap_false.
      r_result = me->_get_forbidden( ).
      RETURN.
    ENDIF.

    TRY.

        DATA(lt_fields) = me->_get_fields( l_table ).

        DATA(lt_values) = me->_parse_values( i_values ).

        CREATE DATA ls_record TYPE (l_table).
        ASSIGN ls_record->* TO <ls_record>.

        " Not deserialized directly into the record, because values that are
        " too long would be truncated without notice
        LOOP AT lt_values INTO DATA(ls_value).

          DATA(ls_field) = me->_get_field( i_field  = ls_value-field
                                           i_fields = lt_fields ).

          " The client is always set by ABAP SQL. Null means initial.
          IF ls_field-datatype = 'CLNT' OR ls_value-value IS NOT BOUND.
            CONTINUE.
          ENDIF.

          DATA(l_text) = me->_get_text( i_value = ls_value-value
                                        i_name  = ls_field-fieldname ).

          IF l_text IS INITIAL.
            CONTINUE.
          ENDIF.

          IF me->_is_valid_value( i_value = l_text
                                  i_field = ls_field ) = abap_false.
            me->_raise( |Invalid or too long value for field { ls_field-fieldname }.| ).
          ENDIF.

          ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE <ls_record> TO <l_value>.

          IF sy-subrc <> 0.
            me->_raise( |Field { ls_field-fieldname } cannot be set.| ).
          ENDIF.

          <l_value> = l_text.

        ENDLOOP.

        IF <ls_record> IS INITIAL.
          me->_raise( `No field values were received.` ).
        ENDIF.

        INSERT INTO (l_table) VALUES @<ls_record>.

        IF sy-subrc = 0.
          r_result = VALUE #( status = mc_status_ok text = `Success. 1 record(s) inserted.` ).
        ELSE.
          r_result = VALUE #( status = mc_status_ok text = `Insert failed. 0 record(s) inserted. The key may already exist.` ).
        ENDIF.

      CATCH cx_abap_invalid_value INTO DATA(lo_invalid).
        r_result = VALUE #( status = mc_status_invalid text = lo_invalid->value ).

      CATCH cx_root.
        r_result = VALUE #( status = mc_status_error text = `Tool execution failed. 0 record(s) inserted.` ).

    ENDTRY.

  ENDMETHOD.

  METHOD update.

    DATA(l_table) = to_upper( condense( i_table ) ).

    IF me->_is_authorized( i_table     = l_table
                           i_operation = 'UPDATE' ) = abap_false.
      r_result = me->_get_forbidden( ).
      RETURN.
    ENDIF.

    TRY.

        DATA(lt_fields) = me->_get_fields( l_table ).

        DATA(l_set) = me->_build_set( i_json   = i_values
                                      i_fields = lt_fields ).

        DATA(l_where) = me->_build_where( i_json   = i_conditions
                                          i_fields = lt_fields ).

        me->_check_row_count( i_table = l_table
                              i_where = l_where ).

        UPDATE (l_table) SET (l_set) WHERE (l_where).

        DATA(l_count) = sy-dbcnt.

        " The data may have changed since the row count was checked
        IF l_count > mc_max_changed_rows.
          ROLLBACK WORK.
          me->_raise( `Too many records affected. Nothing was changed.` ).
        ENDIF.

        r_result-status = mc_status_ok.

        IF l_count > 0.
          r_result-text = |Success. { l_count } record(s) updated.|.
        ELSE.
          r_result-text = `Update failed. 0 record(s) updated.`.
        ENDIF.

      CATCH cx_abap_invalid_value INTO DATA(lo_invalid).
        r_result = VALUE #( status = mc_status_invalid text = lo_invalid->value ).

      CATCH cx_root.
        r_result = VALUE #( status = mc_status_error text = `Tool execution failed.` ).

    ENDTRY.

  ENDMETHOD.

  METHOD delete.

    DATA(l_table) = to_upper( condense( i_table ) ).

    IF me->_is_authorized( i_table     = l_table
                           i_operation = 'DELETE' ) = abap_false.
      r_result = me->_get_forbidden( ).
      RETURN.
    ENDIF.

    TRY.

        DATA(l_where) = me->_build_where( i_json   = i_conditions
                                          i_fields = me->_get_fields( l_table ) ).

        me->_check_row_count( i_table = l_table
                              i_where = l_where ).

        DELETE FROM (l_table) WHERE (l_where).

        DATA(l_count) = sy-dbcnt.

        " The data may have changed since the row count was checked
        IF l_count > mc_max_changed_rows.
          ROLLBACK WORK.
          me->_raise( `Too many records affected. Nothing was changed.` ).
        ENDIF.

        r_result-status = mc_status_ok.

        IF l_count > 0.
          r_result-text = |Success. { l_count } record(s) deleted.|.
        ELSE.
          r_result-text = `Delete failed. 0 record(s) deleted.`.
        ENDIF.

      CATCH cx_abap_invalid_value INTO DATA(lo_invalid).
        r_result = VALUE #( status = mc_status_invalid text = lo_invalid->value ).

      CATCH cx_root.
        r_result = VALUE #( status = mc_status_error text = `Tool execution failed.` ).

    ENDTRY.

  ENDMETHOD.

  METHOD _is_authorized.

    DATA: l_name   TYPE tvarvc-name,
          lt_range TYPE RANGE OF tvarvc-low.

    r_authorized = abap_false.

    IF NOT matches( val = i_table regex = '[A-Z0-9_/]{1,30}' ).
      RETURN.
    ENDIF.

    " The whitelist itself must never be changed by these tools
    IF i_table = 'TVARVC' ##NO_TEXT.
      RETURN.
    ENDIF.

    l_name = |{ me->_whitelist_prefix }_{ i_operation }_WHITELIST|.

    " Used as a range: single values, patterns (CP), intervals (BT) and
    " exclusions (sign E) are supported
    SELECT sign, opti, low, high
      FROM tvarvc
      WHERE name = @l_name
        AND type = 'S'
        AND sign IN ( 'I', 'E' )
      INTO TABLE @lt_range.

    " An empty range, or one with exclusions only, would allow every other
    " table. At least one inclusion is required.
    IF NOT line_exists( lt_range[ sign = 'I' ] ).
      RETURN.
    ENDIF.

    LOOP AT lt_range ASSIGNING FIELD-SYMBOL(<ls_range>).
      <ls_range>-low = to_upper( <ls_range>-low ).
      <ls_range>-high = to_upper( <ls_range>-high ).
    ENDLOOP.

    r_authorized = boolc( i_table IN lt_range ).

  ENDMETHOD.

  METHOD _get_fields.

    DATA l_tabname TYPE ddobjname.

    l_tabname = i_table.

    CALL FUNCTION 'DDIF_FIELDINFO_GET'
      EXPORTING
        tabname        = l_tabname
      TABLES
        dfies_tab      = r_fields
      EXCEPTIONS
        not_found      = 1
        internal_error = 2
        OTHERS         = 3.

    IF sy-subrc <> 0 OR r_fields IS INITIAL.
      me->_raise( `Table definition not found.` ).
    ENDIF.

  ENDMETHOD.

  METHOD _get_field.

    DATA(l_field) = to_upper( condense( i_field ) ).

    READ TABLE i_fields INTO r_field
      WITH KEY fieldname = l_field.

    IF sy-subrc <> 0.

      " The text may end up in an HTTP status line
      l_field = replace( val = l_field regex = '[^A-Z0-9_/]' with = '?' occ = 0 ).

      me->_raise( |Unknown field { substring( val = l_field len = nmin( val1 = 30 val2 = strlen( l_field ) ) ) }.| ).

    ENDIF.

  ENDMETHOD.

  METHOD _parse_conditions.

    FIELD-SYMBOLS: <lt_objects> TYPE ANY TABLE,
                   <lr_object>  TYPE REF TO data.

    DATA: lr_data      TYPE REF TO data,
          ls_condition TYPE ty_condition.

    DATA(l_format_error) = `Invalid conditions. Expected JSON: [{"field":"F1","operator":"=","value":"A"},{"field":"F2","operator":"IN","value":["B","C"]}]`.

    DATA(l_json) = condense( i_json ).

    IF l_json IS INITIAL OR l_json = '[]'.
      RETURN.
    ENDIF.

    " Deserialized generically, because a typed target would silently ignore
    " unknown names and could not tell empty values from missing ones
    /ui2/cl_json=>deserialize(
      EXPORTING
        json = i_json
      CHANGING
        data = lr_data
    ).

    IF lr_data IS BOUND AND
       cl_abap_typedescr=>describe_by_data_ref( lr_data )->kind = cl_abap_typedescr=>kind_table.

      ASSIGN lr_data->* TO <lt_objects>.

      LOOP AT <lt_objects> ASSIGNING <lr_object>.

        CLEAR ls_condition.

        DATA(lt_components) = me->_get_components( <lr_object> ).

        LOOP AT lt_components INTO DATA(ls_component).

          CASE ls_component-field.
            WHEN 'FIELD'.
              ls_condition-field = me->_get_text( i_value = ls_component-value
                                                  i_name  = ls_component-field ).
            WHEN 'OPERATOR'.
              ls_condition-operator = to_upper( condense( me->_get_text( i_value = ls_component-value
                                                                         i_name  = ls_component-field ) ) ).
            WHEN 'VALUE'.
              ls_condition-value = ls_component-value.
            WHEN OTHERS.
              me->_raise( l_format_error ).
          ENDCASE.

        ENDLOOP.

        IF ls_condition-field IS INITIAL OR
           ls_condition-operator IS INITIAL OR
           ls_condition-value IS NOT BOUND.
          me->_raise( l_format_error ).
        ENDIF.

        APPEND ls_condition TO r_conditions.

      ENDLOOP.

    ENDIF.

    " Conditions were sent but not understood. Never continue without them.
    IF r_conditions IS INITIAL.
      me->_raise( l_format_error ).
    ENDIF.

  ENDMETHOD.

  METHOD _parse_values.

    DATA lr_data TYPE REF TO data.

    /ui2/cl_json=>deserialize(
      EXPORTING
        json = i_json
      CHANGING
        data = lr_data
    ).

    r_values = me->_get_components( lr_data ).

    IF r_values IS INITIAL.
      me->_raise( `Invalid values. Expected JSON: {"FIELD1":"A","FIELD2":10.5}` ).
    ENDIF.

  ENDMETHOD.

  METHOD _get_components.

    FIELD-SYMBOLS: <ls_object> TYPE any,
                   <lr_value>  TYPE REF TO data.

    IF i_object IS NOT BOUND.
      RETURN.
    ENDIF.

    DATA(lo_type) = cl_abap_typedescr=>describe_by_data_ref( i_object ).

    IF lo_type->kind <> cl_abap_typedescr=>kind_struct.
      RETURN.
    ENDIF.

    ASSIGN i_object->* TO <ls_object>.

    LOOP AT CAST cl_abap_structdescr( lo_type )->components INTO DATA(ls_component).

      ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_object> TO <lr_value>.

      APPEND VALUE #( field = ls_component-name
                      value = <lr_value> ) TO r_components.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_text.

    FIELD-SYMBOLS <l_value> TYPE simple.

    IF i_value IS NOT BOUND OR
       cl_abap_typedescr=>describe_by_data_ref( i_value )->kind <> cl_abap_typedescr=>kind_elem.
      me->_raise( |A single value is expected for { i_name }.| ).
    ENDIF.

    ASSIGN i_value->* TO <l_value>.

    r_text = |{ <l_value> }|.

  ENDMETHOD.

  METHOD _build_field_list.

    DATA(l_fieldlist) = condense( i_fieldlist ).

    IF l_fieldlist = '*'.
      r_fieldlist = l_fieldlist.
      RETURN.
    ENDIF.

    DATA lt_selected TYPE string_table.

    SPLIT l_fieldlist AT ',' INTO TABLE DATA(lt_names).

    LOOP AT lt_names INTO DATA(l_name).

      DATA(ls_field) = me->_get_field( i_field  = l_name
                                       i_fields = i_fields ).

      IF line_exists( lt_selected[ table_line = ls_field-fieldname ] ).
        CONTINUE.
      ENDIF.

      APPEND ls_field-fieldname TO lt_selected.

      IF r_fieldlist IS INITIAL.
        r_fieldlist = ls_field-fieldname.
      ELSE.
        r_fieldlist = |{ r_fieldlist }, { ls_field-fieldname }|.
      ENDIF.

    ENDLOOP.

    IF r_fieldlist IS INITIAL.
      me->_raise( `The field list is empty.` ).
    ENDIF.

  ENDMETHOD.

  METHOD _create_records.

    DATA lt_components TYPE cl_abap_structdescr=>component_table.

    CREATE DATA r_records TYPE STANDARD TABLE OF (i_table).

    IF i_fieldlist = '*'.
      RETURN.
    ENDIF.

    " Only the selected fields, otherwise the others would be returned
    " with initial values, as if they were empty in the database
    DATA(lo_table) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data_ref( r_records ) ).
    DATA(lo_line) = CAST cl_abap_structdescr( lo_table->get_table_line_type( ) ).

    SPLIT i_fieldlist AT `, ` INTO TABLE DATA(lt_names).

    LOOP AT lt_names INTO DATA(l_name).

      IF NOT line_exists( lo_line->components[ name = l_name ] ).
        me->_raise( |Field { l_name } cannot be selected.| ).
      ENDIF.

      APPEND VALUE #( name = l_name
                      type = lo_line->get_component_type( l_name ) ) TO lt_components.

    ENDLOOP.

    DATA(lo_records) = cl_abap_tabledescr=>create( cl_abap_structdescr=>create( p_components = lt_components
                                                                                p_strict     = abap_false ) ).

    CREATE DATA r_records TYPE HANDLE lo_records.

  ENDMETHOD.

  METHOD _build_where.

    DATA l_condition TYPE string.

    DATA(lt_conditions) = me->_parse_conditions( i_json ).

    LOOP AT lt_conditions INTO DATA(ls_condition).

      DATA(ls_field) = me->_get_field( i_field  = ls_condition-field
                                       i_fields = i_fields ).

      IF ls_field-datatype = 'CLNT'.
        me->_raise( `Conditions on the client field are not allowed.` ).
      ENDIF.

      CASE ls_condition-operator.

        WHEN '=' OR '<>' OR '<' OR '<=' OR '>' OR '>='.

          l_condition = |{ ls_field-fieldname } { ls_condition-operator } { me->_build_literal( i_value = ls_condition-value i_field = ls_field ) }|.

        WHEN 'LIKE' OR 'NOT LIKE'.

          l_condition = |{ ls_field-fieldname } LIKE { me->_build_literal( i_value = ls_condition-value i_field = ls_field i_is_pattern = abap_true ) }|.

          IF ls_condition-operator = 'NOT LIKE'.
            l_condition = |NOT { l_condition }|.
          ENDIF.

        WHEN 'IN'.

          l_condition = me->_build_in( i_value = ls_condition-value
                                       i_field = ls_field ).

        WHEN OTHERS.

          me->_raise( `Unsupported operator. Use =, <>, <, <=, >, >=, LIKE, NOT LIKE or IN.` ).

      ENDCASE.

      IF r_where IS INITIAL.
        r_where = l_condition.
      ELSE.
        r_where = |{ r_where } AND { l_condition }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _build_in.

    FIELD-SYMBOLS: <lt_values> TYPE ANY TABLE,
                   <lr_value>  TYPE REF TO data.

    IF cl_abap_typedescr=>describe_by_data_ref( i_value )->kind = cl_abap_typedescr=>kind_table.

      ASSIGN i_value->* TO <lt_values>.

      LOOP AT <lt_values> ASSIGNING <lr_value>.

        DATA(l_comparison) = |{ i_field-fieldname } = { me->_build_literal( i_value = <lr_value> i_field = i_field ) }|.

        IF r_condition IS INITIAL.
          r_condition = l_comparison.
        ELSE.
          r_condition = |{ r_condition } OR { l_comparison }|.
        ENDIF.

      ENDLOOP.

    ENDIF.

    IF r_condition IS INITIAL.
      me->_raise( `The operator IN requires a list of values.` ).
    ENDIF.

    r_condition = |( { r_condition } )|.

  ENDMETHOD.

  METHOD _build_set.

    DATA(lt_values) = me->_parse_values( i_json ).

    LOOP AT lt_values INTO DATA(ls_value).

      DATA(ls_field) = me->_get_field( i_field  = ls_value-field
                                       i_fields = i_fields ).

      IF ls_field-datatype = 'CLNT'.
        me->_raise( `The client field cannot be changed.` ).
      ENDIF.

      DATA(l_assignment) = |{ ls_field-fieldname } = { me->_build_literal( i_value = ls_value-value i_field = ls_field ) }|.

      IF r_set IS INITIAL.
        r_set = l_assignment.
      ELSE.
        r_set = |{ r_set }, { l_assignment }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _build_literal.

    DATA(l_text) = me->_get_text( i_value = i_value
                                  i_name  = i_field-fieldname ).

    IF strlen( l_text ) > mc_max_literal.
      me->_raise( |Value too long for field { i_field-fieldname }. At most { mc_max_literal } characters are allowed.| ).
    ENDIF.

    " LIKE patterns may be longer than the field
    IF i_is_pattern = abap_false AND me->_is_valid_value( i_value = l_text
                                                          i_field = i_field ) = abap_false.
      me->_raise( |Invalid or too long value for field { i_field-fieldname }.| ).
    ENDIF.

    IF i_is_pattern = abap_false AND i_field-datatype(3) = 'INT'.
      r_literal = l_text.
    ELSE.
      r_literal = cl_abap_dyn_prg=>quote( l_text ).
    ENDIF.

  ENDMETHOD.

  METHOD _is_valid_value.

    DATA: l_length   TYPE i,
          l_decimals TYPE i,
          l_number   TYPE decfloat34,
          l_limit    TYPE decfloat34,
          l_integer  TYPE string,
          l_fraction TYPE string.

    l_length = i_field-leng.
    l_decimals = i_field-decimals.

    r_valid = abap_false.

    CASE i_field-datatype.

      WHEN 'INT1' OR 'INT2' OR 'INT4' OR 'INT8'.

        IF NOT matches( val = i_value regex = '-?[0-9]{1,19}' ).
          RETURN.
        ENDIF.

        l_number = i_value.

        CASE i_field-datatype.
          WHEN 'INT1'.
            l_limit = 255.
          WHEN 'INT2'.
            l_limit = 32767.
          WHEN 'INT4'.
            l_limit = 2147483647.
          WHEN OTHERS.
            l_limit = '9223372036854775807'.
        ENDCASE.

        IF abs( l_number ) > l_limit OR ( i_field-datatype = 'INT1' AND l_number < 0 ).
          RETURN.
        ENDIF.

      WHEN 'DEC' OR 'CURR' OR 'QUAN' OR 'D16D' OR 'D34D'.

        IF NOT matches( val = i_value regex = '-?[0-9]+(\.[0-9]+)?' ).
          RETURN.
        ENDIF.

        SPLIT replace( val = i_value sub = '-' with = '' ) AT '.' INTO l_integer l_fraction.

        l_integer = shift_left( val = l_integer sub = '0' ).
        l_fraction = shift_right( val = l_fraction sub = '0' ).

        IF strlen( l_integer ) > l_length - l_decimals OR strlen( l_fraction ) > l_decimals.
          RETURN.
        ENDIF.

      WHEN 'FLTP' OR 'D16R' OR 'D16S' OR 'D34R' OR 'D34S'.

        IF NOT matches( val = i_value regex = '-?[0-9]+(\.[0-9]+)?' ).
          RETURN.
        ENDIF.

      WHEN 'RAW' OR 'LRAW' OR 'RSTR'.

        IF NOT matches( val = i_value regex = '([0-9A-F]{2})*' ).
          RETURN.
        ENDIF.

        IF l_length > 0 AND strlen( i_value ) > l_length * 2.
          RETURN.
        ENDIF.

      WHEN OTHERS.

        IF i_field-datatype = 'NUMC' OR i_field-datatype = 'DATS' OR i_field-datatype = 'TIMS'.
          IF NOT matches( val = i_value regex = '[0-9]*' ).
            RETURN.
          ENDIF.
        ENDIF.

        " Longer values would be truncated without notice. Strings have length 0.
        IF l_length > 0 AND strlen( i_value ) > l_length.
          RETURN.
        ENDIF.

    ENDCASE.

    r_valid = abap_true.

  ENDMETHOD.

  METHOD _check_row_count.

    DATA l_count TYPE i.

    IF i_where IS INITIAL.
      me->_raise( `At least one condition is required.` ).
    ENDIF.

    SELECT COUNT(*)
      FROM (i_table)
      WHERE (i_where)
      INTO @l_count.

    IF l_count > mc_max_changed_rows.
      me->_raise( |{ l_count } records match, at most { mc_max_changed_rows } are allowed. Nothing was changed.| ).
    ENDIF.

  ENDMETHOD.

  METHOD _raise.

    RAISE EXCEPTION TYPE cx_abap_invalid_value
      EXPORTING
        value = i_text.

  ENDMETHOD.

  METHOD _get_forbidden.

    r_result-status = mc_status_forbidden.
    r_result-text = `You are not authorized to perform this operation on this table.`.

  ENDMETHOD.

ENDCLASS.

