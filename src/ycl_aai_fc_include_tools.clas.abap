CLASS ycl_aai_fc_include_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'PROG',
               mc_uri    TYPE string      VALUE '/sap/bc/adt/programs/includes'.

    TYPES ty_string_t TYPE STANDARD TABLE OF string WITH DEFAULT KEY.

    METHODS read
      IMPORTING
                i_include_name    TYPE yde_aai_fc_include_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_include_name      TYPE yde_aai_fc_include_name OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS create
      IMPORTING
                i_include_name      TYPE yde_aai_fc_include_name
                i_short_description TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update
      IMPORTING
                i_include_name      TYPE yde_aai_fc_include_name
                i_short_description TYPE as4text OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_source            TYPE string
      RETURNING VALUE(r_response)   TYPE string.

    METHODS check_syntax
      IMPORTING
                i_include_name    TYPE yde_aai_fc_include_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS activate
      IMPORTING
                i_include_name    TYPE yde_aai_fc_include_name
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    DATA _t_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    DATA _lock_handle TYPE string.

    METHODS _is_authorized
      IMPORTING
                i_include_name      TYPE yde_aai_fc_include_name
                i_mode              TYPE csequence DEFAULT 'SHOW'
      RETURNING VALUE(r_authorized) TYPE abap_bool.

    METHODS _get_properties
      IMPORTING
        i_include_name  TYPE yde_aai_fc_include_name
      EXPORTING
        e_error_message TYPE string
        e_s_incl_data   TYPE cl_sedi_adt_res_source=>ty_prog_data.

    METHODS _set_properties
      IMPORTING
        i_include_name      TYPE yde_aai_fc_include_name
        i_s_incl_data       TYPE cl_sedi_adt_res_source=>ty_prog_data
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_success           TYPE abap_bool
        e_error_description TYPE string.

    METHODS _get_source_code
      IMPORTING
        i_include_name TYPE yde_aai_fc_include_name
      EXPORTING
        e_error        TYPE string
        e_source       TYPE string.

    METHODS _check_owner
      IMPORTING
        i_include_name   TYPE yde_aai_fc_include_name
      EXPORTING
        e_error          TYPE string
        e_generated      TYPE abap_bool
        e_function_group TYPE tadir-obj_name.

    METHODS _get_uri
      IMPORTING
                i_include_name TYPE yde_aai_fc_include_name
      RETURNING VALUE(r_uri)   TYPE string.

    METHODS _get_main_program
      IMPORTING
        i_include_name TYPE yde_aai_fc_include_name
      EXPORTING
        e_main_program TYPE progname
        e_uri          TYPE string.

    METHODS _get_error
      IMPORTING
                i_s_response   TYPE sadt_rest_response
      RETURNING VALUE(r_error) TYPE string.

    METHODS _lock
      IMPORTING
        i_include_name TYPE yde_aai_fc_include_name
      EXPORTING
        e_error        TYPE string.

    METHODS _unlock
      IMPORTING
        i_include_name TYPE yde_aai_fc_include_name.

    METHODS _is_active
      IMPORTING
                i_include_name     TYPE yde_aai_fc_include_name
      RETURNING VALUE(r_is_active) TYPE abap_bool.

    METHODS _deserialize_check_run_reports
      IMPORTING
        i_xml                TYPE xstring
      EXPORTING
        et_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

ENDCLASS.



CLASS ycl_aai_fc_include_tools IMPLEMENTATION.

  METHOD read.

    DATA(l_include_name) = i_include_name.

    l_include_name = to_upper( condense( l_include_name ) ).

    "Includes of function groups have no entry of their own in TADIR
    SELECT SINGLE subc
      FROM progdir
      WHERE name = @l_include_name
      INTO @DATA(l_subc).

    IF sy-subrc <> 0.
      r_response = |Include { l_include_name } not found.|.
      RETURN.
    ENDIF.

    IF l_subc <> 'I'.
      r_response = |{ l_include_name } is a program, not an include. Use the program tools instead (e.g. read_program).|.
      RETURN.
    ENDIF.

    IF me->_is_authorized( l_include_name ) = abap_false.
      r_response = |No authorization to read the include { l_include_name } source code.|.
      RETURN.
    ENDIF.

    me->_get_source_code(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_error        = DATA(l_error)
        e_source       = DATA(l_source)
    ).

    IF l_error IS NOT INITIAL.
      r_response = |The source code of include { l_include_name } could not be read. { l_error }|.
      RETURN.
    ENDIF.

    me->_get_properties(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_s_incl_data  = DATA(ls_incl_data)
    ).

    r_response = |Include: { l_include_name }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Description: { ls_incl_data-description }|.

    IF ls_incl_data-main_program-name IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Main program: { ls_incl_data-main_program-name }|.
    ENDIF.

    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```abap|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_source }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```|.

  ENDMETHOD.

  METHOD search.

    DATA: l_include           TYPE string,
          l_short_description TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    "Includes have the same object type as programs (R3TR PROG)
    SELECT a~obj_name, b~text
      FROM tadir AS a LEFT OUTER JOIN trdirt AS b
      ON b~name = a~obj_name
      AND b~sprsl = @sy-langu
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag <> @abap_true
        AND EXISTS ( SELECT name
                           FROM progdir
                           WHERE name = a~obj_name
                             AND subc = 'I' )
      ORDER BY a~obj_name
      INTO TABLE @DATA(lt_includes).                    "#EC CI_GENBUFF #EC CI_BUFFJOIN

    IF sy-subrc <> 0.
      r_response = |No include found in package { l_package }.|.
      RETURN.
    ENDIF.

    l_include = |*{ i_include_name }*|.

    l_short_description = |*{ i_short_description }*|.

    LOOP AT lt_includes ASSIGNING FIELD-SYMBOL(<ls_include>).

      IF i_include_name IS NOT INITIAL AND NOT <ls_include>-obj_name CP l_include.
        CONTINUE.
      ENDIF.

      IF i_short_description IS NOT INITIAL AND NOT <ls_include>-text CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_response = |{ r_response }Include: { <ls_include>-obj_name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { <ls_include>-text }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No include matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD create.

    DATA: ls_request   TYPE sadt_rest_request,
          ls_response  TYPE sadt_rest_response,
          ls_incl_data TYPE cl_sedi_adt_res_source=>ty_prog_data.

    DATA(l_include_name) = i_include_name.

    l_include_name = to_upper( condense( l_include_name ) ).

    IF l_include_name IS INITIAL.
      r_response = |The include was not created. The include name is missing.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_include_name
        AND delflag <> @abap_true
      INTO @DATA(l_exists).

    IF sy-subrc = 0.
      r_response = |Include { l_include_name } already exists.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ mc_uri }?corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.programs.includes.v2+xml' ) ).

    ls_incl_data-description = i_short_description.
    ls_incl_data-language = sy-langu.
    ls_incl_data-name = l_include_name.
    ls_incl_data-type = cl_sedi_adt_res_source=>co_wb_type_include.
    ls_incl_data-responsible = sy-uname.
    ls_incl_data-master_system = sy-sysid.
    ls_incl_data-master_language = sy-langu.
    ls_incl_data-package_ref-name = to_upper( condense( i_package ) ).

    TRY.

        CALL TRANSFORMATION sedi_adt_include
          SOURCE
            incl_data = ls_incl_data
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.

        r_response = |An error occurred while creating the include { l_include_name }.|.

        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    DATA(l_error) = me->_get_error( ls_response ).

    IF l_error IS NOT INITIAL.
      r_response = |Include { l_include_name } was not created. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Include { l_include_name } created successfully!|.

  ENDMETHOD.

  METHOD update.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    DATA(l_include_name) = i_include_name.

    l_include_name =  to_upper( condense( l_include_name ) ).

    "Includes of function groups have no entry of their own in TADIR
    SELECT SINGLE subc
      FROM progdir
      WHERE name = @l_include_name
      INTO @DATA(l_subc).

    IF sy-subrc <> 0.
      r_response = |Include { l_include_name } not found.|.
      RETURN.
    ENDIF.

    IF l_subc <> 'I'.
      r_response = |{ l_include_name } is a program, not an include. Use the program tools instead (e.g. update_program).|.
      RETURN.
    ENDIF.

    me->_check_owner(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_error        = DATA(l_owner_error)
        e_generated    = DATA(l_generated)
    ).

    IF l_owner_error IS NOT INITIAL.
      r_response = |Include { l_include_name } was not updated. { l_owner_error }|.
      RETURN.
    ENDIF.

    IF l_generated = abap_true.
      r_response = |Include { l_include_name } was not updated. Generated includes are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF i_source IS INITIAL.
      r_response = |Include { l_include_name } was not updated. The source code is empty.|.
      RETURN.
    ENDIF.

    me->_lock(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_error        = DATA(l_lock_error)
    ).

    IF l_lock_error IS NOT INITIAL.
      r_response = |Include { l_include_name } was not updated. { l_lock_error }|.
      RETURN.
    ENDIF.

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ me->_get_uri( l_include_name ) }/source/main?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'text/plain' )

                                        ( name = 'Content-Type'
                                          value = 'text/plain' ) ).

    ls_request-message_body = cl_abap_codepage=>convert_to( source = i_source ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    DATA(l_error) = me->_get_error( ls_response ).

    IF l_error IS NOT INITIAL.

      me->_unlock( l_include_name ).

      r_response = |Include { l_include_name } was not updated. { l_error }|.

      RETURN.

    ENDIF.

    IF i_short_description IS NOT INITIAL.

      me->_get_properties(
        EXPORTING
          i_include_name  = l_include_name
        IMPORTING
          e_error_message = DATA(l_error_description)
          e_s_incl_data   = DATA(ls_incl_data)
      ).

      "Without the current properties, the update would overwrite them with initial values
      IF l_error_description IS INITIAL.

        ls_incl_data-description = i_short_description.

        me->_set_properties(
          EXPORTING
            i_include_name      = l_include_name
            i_transport_request = i_transport_request
            i_s_incl_data       = ls_incl_data
          IMPORTING
            e_error_description = l_error_description
        ).

      ENDIF.

      IF l_error_description IS NOT INITIAL.

        me->_unlock( l_include_name ).

        r_response = |Include { l_include_name } source code updated but the description was not. Error: { l_error_description }|.

        RETURN.

      ENDIF.

    ENDIF.

    me->_unlock( l_include_name ).

    r_response = |Include { l_include_name } updated successfully!|.

  ENDMETHOD.

  METHOD check_syntax.

    DATA lt_checkrun_objects TYPE seu_adt_check_run_objects.

    DATA ls_request  TYPE sadt_rest_request.
    DATA ls_response TYPE sadt_rest_response.

    FREE r_response.

    FREE me->_t_check_run_reports.

    DATA(l_include_name) = i_include_name.

    l_include_name = to_upper( condense( l_include_name ) ).

    "Includes of function groups have no entry of their own in TADIR
    SELECT SINGLE subc
      FROM progdir
      WHERE name = @l_include_name
      INTO @DATA(l_subc).

    IF sy-subrc <> 0.
      r_response = |Include { l_include_name } not found.|.
      RETURN.
    ENDIF.

    IF l_subc <> 'I'.
      r_response = |{ l_include_name } is a program, not an include. Use the program tools instead (e.g. check_program_syntax).|.
      RETURN.
    ENDIF.

    "Includes can only be checked in the context of a main program
    me->_get_main_program(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_main_program = DATA(l_main_program)
        e_uri          = DATA(l_main_program_uri)
    ).

    IF l_main_program_uri IS INITIAL.
      r_response = |The syntax check of include { l_include_name } could not be executed. SAP did not find a main program that uses it.|.
      RETURN.
    ENDIF.

    DATA(l_include_uri) = |{ mc_uri }/{ cl_http_utility=>escape_url( to_lower( l_include_name ) ) }|.

    ls_request-request_line-method = 'POST'.
    ls_request-request_line-uri = '/sap/bc/adt/checkruns?reporters=abapCheckRun'.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.checkobjects+xml' )   ).

    lt_checkrun_objects = VALUE #( ( object_reference-uri = |{ l_include_uri }?context={ cl_http_utility=>escape_url( l_main_program_uri ) }|
                                     version = 'inactive' ) ).

    TRY.

        CALL TRANSFORMATION sadt_check_run_objects
          SOURCE
            checkrunobjects = lt_checkrun_objects
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.
        r_response = |The syntax check of include { l_include_name } could not be executed.|.
        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    IF condense( ls_response-status_line-status_code ) <> '200'.
      r_response = |The syntax check of include { l_include_name } could not be executed: { ls_response-status_line-status_code } { ls_response-status_line-reason_phrase }|.
      RETURN.
    ENDIF.

    me->_deserialize_check_run_reports(
      EXPORTING
        i_xml                = ls_response-message_body
      IMPORTING
        et_check_run_reports = me->_t_check_run_reports
    ).

    IF me->_t_check_run_reports IS INITIAL.
      r_response = |The syntax check of include { l_include_name } returned no report. The result is unknown.|.
      RETURN.
    ENDIF.

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_report>)
      WHERE status <> if_adt_check_run_response=>c_s_check_run_status-processed.
      r_response = |The syntax check of include { l_include_name } was not processed: { <ls_report>-status_text }|.
      RETURN.
    ENDLOOP.

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_check_run_report>).

      LOOP AT <ls_check_run_report>-results ASSIGNING FIELD-SYMBOL(<ls_result>).

        SPLIT <ls_result>-uri AT '#start=' INTO TABLE DATA(lt_parts).

        IF lines( lt_parts ) = 2.

          SPLIT lt_parts[ 2 ] AT ',' INTO DATA(l_line) DATA(l_column).

        ENDIF.

        DATA(l_severity) = SWITCH string( <ls_result>-type
                                          WHEN 'W' THEN `Warning: `
                                          WHEN 'I' THEN `Info: `
                                          WHEN 'S' THEN `Info: `
                                          ELSE `Error: ` ).

        r_response = |{ r_response }{ l_severity }{ <ls_result>-shorttext }{ cl_abap_char_utilities=>newline }|.

        "The whole main program is checked, so that messages can refer to other objects
        IF to_lower( <ls_result>-uri ) NS to_lower( l_include_uri ).
          r_response = |{ r_response }Object: { substring_before( val = |{ <ls_result>-uri }#| sub = '#' ) }{ cl_abap_char_utilities=>newline }|.
        ENDIF.

        IF l_line IS NOT INITIAL.

          r_response = |{ r_response }Line: { l_line }{ cl_abap_char_utilities=>newline }|.

          IF l_column IS NOT INITIAL.
            r_response = |{ r_response }Column: { l_column }{ cl_abap_char_utilities=>newline }|.
          ENDIF.

        ENDIF.

        CLEAR: l_line, l_column.

      ENDLOOP.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |The include { l_include_name } has no syntax errors (checked with main program { l_main_program }).|.
    ENDIF.

  ENDMETHOD.

  METHOD _is_authorized.

    "Mode ('INSERT','MODIFY','SHOW','FREE')

    r_authorized = abap_true.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                     = i_mode
        object                   = i_include_name
        object_class             = mc_object
        suppress_corr_check      = abap_true
        suppress_language_check  = abap_true
        suppress_extend_dialog   = abap_true
      EXCEPTIONS
        canceled_in_corr         = 1
        enqueued_by_user         = 2
        enqueue_system_failure   = 3
        illegal_parameter_values = 4
        locked_by_author         = 5
        no_modify_permission     = 6
        no_show_permission       = 7
        permission_failure       = 8
        request_language_denied  = 9
        OTHERS                   = 10.

    IF sy-subrc <> 0.
      r_authorized = abap_false.
    ENDIF.

  ENDMETHOD.

  METHOD _get_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_s_incl_data, e_error_message.

    DATA(l_include_name) = to_lower( condense( i_include_name ) ).

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( l_include_name ) }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.programs.includes.v2+xml' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    e_error_message = me->_get_error( ls_response ).

    IF e_error_message IS NOT INITIAL.
      RETURN.
    ENDIF.

    TRY.

        CALL TRANSFORMATION sedi_adt_include
          SOURCE XML ls_response-message_body
          RESULT incl_data = e_s_incl_data.

      CATCH cx_transformation_error INTO DATA(lo_ex).
        CLEAR e_s_incl_data.
        e_error_message = lo_ex->get_text( ).
    ENDTRY.

  ENDMETHOD.

  METHOD _set_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error_description,
           e_success.

    DATA(l_include_name) = to_lower( condense( i_include_name ) ).
    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( l_include_name ) }?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )

                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.programs.includes.v2+xml' ) ).

    TRY.

        CALL TRANSFORMATION sedi_adt_include
          SOURCE incl_data = i_s_incl_data
          RESULT XML ls_request-message_body.

      CATCH cx_transformation_error INTO DATA(lo_ex).
        e_error_description = lo_ex->get_text( ).
        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    e_error_description = me->_get_error( ls_response ).

    e_success = xsdbool( e_error_description IS INITIAL ).

  ENDMETHOD.

  METHOD _get_source_code.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error, e_source.

    DATA(l_include_name) = to_lower( condense( i_include_name ) ).

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( l_include_name ) }/source/main|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'text/plain' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    e_error = me->_get_error( ls_response ).

    IF e_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    e_source = cl_abap_codepage=>convert_from( source = ls_response-message_body ).

  ENDMETHOD.

  METHOD activate.

    DATA: lt_objects   TYPE STANDARD TABLE OF dwinactiv,
          ls_object    TYPE dwinactiv,
          lv_no_force  TYPE boole_d,
          lo_checklist TYPE REF TO cl_wb_checklist.

    DATA(l_include_name) = i_include_name.

    l_include_name = to_upper( condense( l_include_name ) ).

    "Includes of function groups have no entry of their own in TADIR
    SELECT SINGLE subc
      FROM progdir
      WHERE name = @l_include_name
      INTO @DATA(l_subc).

    IF sy-subrc <> 0.
      r_response = |Include { l_include_name } not found.|.
      RETURN.
    ENDIF.

    IF l_subc <> 'I'.
      r_response = |{ l_include_name } is a program, not an include. Use the program tools instead (e.g. activate_program).|.
      RETURN.
    ENDIF.

    me->_check_owner(
      EXPORTING
        i_include_name = l_include_name
      IMPORTING
        e_error          = DATA(l_owner_error)
        e_function_group = DATA(l_function_group)
    ).

    IF l_owner_error IS NOT INITIAL.
      r_response = |Include { l_include_name } was not activated. { l_owner_error }|.
      RETURN.
    ENDIF.

    IF me->_is_active( l_include_name ) = abap_true.
      r_response = |Include { l_include_name } is already active.|.
      RETURN.
    ENDIF.

    DATA(l_has_errors) = abap_false.
    DATA(l_has_messages) = abap_false.

    DATA(l_check_response) = me->check_syntax( l_include_name ).

    IF me->_t_check_run_reports IS INITIAL.
      l_has_messages = abap_true. "The check could not be executed
    ENDIF.

    "Only errors prevent the activation. Warnings are returned together with the result
    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_check_run_report>).

      LOOP AT <ls_check_run_report>-results ASSIGNING FIELD-SYMBOL(<ls_result>).

        l_has_messages = abap_true.

        IF <ls_result>-type CA 'AEX'.
          l_has_errors = abap_true.
        ENDIF.

      ENDLOOP.

    ENDLOOP.

    IF l_has_errors = abap_true.
      r_response = |Error(s) found while activating the include { l_include_name }.{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      RETURN.
    ENDIF.

    ls_object-object   = me->mc_object.
    ls_object-obj_name = l_include_name.

    APPEND ls_object TO lt_objects.

    CALL FUNCTION 'RS_WORKING_OBJECTS_ACTIVATE'
      EXPORTING
        suppress_enqueue       = abap_true
        suppress_corr_insert   = abap_true
        ui_decoupled           = abap_true
      IMPORTING
        p_no_force_activation  = lv_no_force
        p_checklist            = lo_checklist
      TABLES
        objects                = lt_objects
      EXCEPTIONS
        excecution_error       = 1
        cancelled              = 2
        insert_into_corr_error = 3
        OTHERS                 = 4.

    IF sy-subrc <> 0.

      r_response = |Error while activating the include { l_include_name }.|.

      IF sy-msgid IS NOT INITIAL.
        MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
          WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4
          INTO DATA(l_activation_message).
        r_response = |{ r_response } { l_activation_message }|.
      ENDIF.

      IF l_has_messages = abap_true.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      ENDIF.

      "Inactive changes that depend on each other can only be activated together
      IF l_function_group IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }If other objects of the function group have inactive changes, activate the function group { l_function_group } instead.|.
      ENDIF.

      RETURN.

    ENDIF.

    IF me->_is_active( l_include_name ) = abap_true.

      r_response = |Include { l_include_name } activated.|.

      IF l_has_messages = abap_true.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |Include { l_include_name } was not activated.{ cl_abap_char_utilities=>newline }|.

    IF lo_checklist IS NOT BOUND.
      RETURN.
    ENDIF.

    lo_checklist->get_error_messages(
      IMPORTING
        p_error_tab = DATA(lt_errors)                 " Error Message Table
    ).

    LOOP AT lt_errors ASSIGNING FIELD-SYMBOL(<ls_error>).

      MESSAGE ID <ls_error>-message-msgid
        TYPE <ls_error>-message-msgty
        NUMBER <ls_error>-message-msgno
        WITH <ls_error>-message-msgv1
             <ls_error>-message-msgv2
             <ls_error>-message-msgv3
             <ls_error>-message-msgv4
        INTO DATA(l_message).

      r_response = |{ r_response }{ l_message }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD _lock.

    DATA: ls_request     TYPE sadt_rest_request,
          ls_response    TYPE sadt_rest_response,
          ls_lock_result TYPE sadt_object_lock_result2.

    CLEAR: e_error, me->_lock_handle.

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->_get_uri( i_include_name ) }?_action=LOCK&accessMode=MODIFY|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.as+xml;charset=UTF-8;dataname=com.sap.adt.lock.result2;q=0.9' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    e_error = me->_get_error( ls_response ).

    IF e_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    TRY.

        CALL TRANSFORMATION sadt_id
          SOURCE XML ls_response-message_body
          RESULT data = ls_lock_result.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    IF ls_lock_result-lock_handle IS INITIAL.
      e_error = |The include could not be locked.|.
      RETURN.
    ENDIF.

    me->_lock_handle = ls_lock_result-lock_handle.

    IF ls_lock_result-modification_support = if_adt_lock_result=>co_mod_support_logged_only.

      me->_unlock( i_include_name ).

      CLEAR me->_lock_handle.

      e_error = |Changing it would be a modification without the Modification Assistant.|.

    ENDIF.

  ENDMETHOD.

  METHOD _unlock.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->_get_uri( i_include_name ) }?_action=UNLOCK&lockHandle={ me->_lock_handle }| ##NO_TEXT.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

  ENDMETHOD.

  METHOD _check_owner.

    DATA: l_include            TYPE rs38l-include,
          l_namespace          TYPE rs38l-namespace,
          l_group              TYPE rs38l-area,
          l_suffix             TYPE rs38l-suffix,
          l_reserved           TYPE c LENGTH 1,
          l_function_group     TYPE tadir-obj_name.

    CLEAR: e_error, e_generated, e_function_group.

    SELECT SINGLE genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @i_include_name
        AND delflag <> @abap_true
      INTO @DATA(l_genflag).

    IF sy-subrc = 0.
      e_generated = xsdbool( l_genflag IS NOT INITIAL ).
      RETURN.
    ENDIF.

    "Includes without an entry of their own belong to another object. Only function groups are supported
    l_include = i_include_name.

    CALL FUNCTION 'FUNCTION_INCLUDE_SPLIT'
      IMPORTING
        namespace     = l_namespace
        group         = l_group
        suffix        = l_suffix
        reserved_name = l_reserved
      CHANGING
        include       = l_include
      EXCEPTIONS
        OTHERS        = 1.

    IF sy-subrc <> 0.
      CLEAR: l_group, l_suffix, l_reserved.
    ENDIF.

    "Includes LxxxU01, LxxxU02, ... contain the function modules
    IF l_reserved IS NOT INITIAL AND l_suffix(1) = 'U' AND l_suffix+1(2) CO '0123456789'.
      e_error = |It contains a function module. Use the function module tools instead.|.
      RETURN.
    ENDIF.

    IF l_group IS NOT INITIAL.

      l_function_group = |{ l_namespace }{ l_group }|.

      SELECT SINGLE genflag
        FROM tadir
        WHERE pgmid = @mc_pgmid
          AND object = 'FUGR'
          AND obj_name = @l_function_group
          AND delflag <> @abap_true
        INTO @l_genflag.

      IF sy-subrc = 0.
        e_generated = xsdbool( l_genflag IS NOT INITIAL ).
        e_function_group = l_function_group.
        RETURN.
      ENDIF.

    ENDIF.

    e_error = |It belongs to another object, e.g. a class.|.

  ENDMETHOD.

  METHOD _get_uri.

    me->_check_owner(
      EXPORTING
        i_include_name   = i_include_name
      IMPORTING
        e_function_group = DATA(l_function_group)
    ).

    "Includes of function groups can be read like other includes, but only changed as part of the function group
    IF l_function_group IS INITIAL.
      r_uri = mc_uri.
    ELSE.
      r_uri = |/sap/bc/adt/functions/groups/{ cl_http_utility=>escape_url( to_lower( l_function_group ) ) }/includes|.
    ENDIF.

    r_uri = |{ r_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_include_name ) ) ) }|.

  ENDMETHOD.

  METHOD _get_main_program.

    DATA lt_main_programs TYPE STANDARD TABLE OF progname.

    CLEAR: e_main_program, e_uri.

    CALL FUNCTION 'RS_GET_MAINPROGRAMS'
      EXPORTING
        name         = i_include_name
        dialog       = abap_false
      TABLES
        mainprograms = lt_main_programs
      EXCEPTIONS
        OTHERS       = 1.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    SORT lt_main_programs.

    LOOP AT lt_main_programs ASSIGNING FIELD-SYMBOL(<l_main_program>).

      TRY.

          e_uri = cl_adt_tools_core_factory=>get_instance( )->get_uri_mapper( )->map_include_to_objref( program = <l_main_program> )->ref_data-uri.

        CATCH cx_adt_rest ##NO_HANDLER.
      ENDTRY.

      IF e_uri IS NOT INITIAL.
        e_main_program = <l_main_program>.
        RETURN.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_error.

    DATA ls_exc_data TYPE sadt_exception.

    DATA l_langu TYPE t002-laiso.

    CLEAR r_error.

    DATA(l_status_code) = condense( i_s_response-status_line-status_code ).

    IF l_status_code CP '2*'. "200 OK, 201 Created, ...
      RETURN.
    ENDIF.

    TRY.

        SELECT SINGLE laiso FROM t002 INTO @l_langu WHERE spras = @sy-langu.

        CALL TRANSFORMATION sadt_exception
          SOURCE XML i_s_response-message_body
          RESULT exception_data = ls_exc_data
                 langu          = l_langu.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    IF ls_exc_data-message IS NOT INITIAL.
      r_error = ls_exc_data-message.
    ELSE.
      r_error = |SAP returned { l_status_code } { i_s_response-status_line-reason_phrase }.|.
    ENDIF.

  ENDMETHOD.

  METHOD _deserialize_check_run_reports.

    TRY.

        CALL TRANSFORMATION st_adt_check_run_reports
          SOURCE XML i_xml
          RESULT checkrunreports = et_check_run_reports.

      CATCH cx_transformation_error.
        RETURN.
    ENDTRY.

  ENDMETHOD.

  METHOD _is_active.

    DATA: lt_messages TYPE STANDARD TABLE OF sprot_u WITH DEFAULT KEY,
          lt_e071     TYPE STANDARD TABLE OF e071 WITH DEFAULT KEY.

    DATA ls_e071 TYPE e071.

    ls_e071-object   = mc_object.
    ls_e071-obj_name = to_upper( condense( i_include_name ) ).
    INSERT ls_e071 INTO TABLE lt_e071.

    CALL FUNCTION 'RS_INACTIVE_OBJECTS_WARNING'
      EXPORTING
        suppress_protocol         = abap_false
        with_program_includes     = abap_false
        suppress_dictionary_check = abap_false
      TABLES
        p_e071                    = lt_e071
        p_xmsg                    = lt_messages.

    r_is_active = boolc( lt_messages IS INITIAL ).

  ENDMETHOD.

ENDCLASS.
