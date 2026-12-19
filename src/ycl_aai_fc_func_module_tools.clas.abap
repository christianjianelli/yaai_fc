CLASS ycl_aai_fc_func_module_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    CONSTANTS: mc_pgmid           TYPE e071-pgmid  VALUE 'R3TR',
               mc_object          TYPE e071-object VALUE 'FUGR',
               mc_object_function TYPE e071-object VALUE 'FUNC',
               mc_uri             TYPE string      VALUE '/sap/bc/adt/functions/groups/&1/fmodules'.

    TYPES ty_string_t TYPE STANDARD TABLE OF string WITH DEFAULT KEY.

    METHODS read
      IMPORTING
                i_function_module TYPE rs38l_fnam
      RETURNING VALUE(r_response) TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_function_module   TYPE rs38l_fnam OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS create
      IMPORTING
                i_function_module   TYPE rs38l_fnam
                i_short_description TYPE as4text
                i_function_group    TYPE rs38l_area
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update
      IMPORTING
                i_function_module   TYPE rs38l_fnam
                i_short_description TYPE as4text OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_source            TYPE string
      RETURNING VALUE(r_response)   TYPE string.

    METHODS check_syntax
      IMPORTING
                i_function_module TYPE rs38l_fnam
      RETURNING VALUE(r_response) TYPE string.

    METHODS activate
      IMPORTING
                i_function_module TYPE rs38l_fnam
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    DATA _t_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    DATA _lock_handle TYPE string.

    METHODS _is_authorized
      IMPORTING
                i_function_module   TYPE rs38l_fnam
                i_mode              TYPE csequence DEFAULT 'SHOW'
      RETURNING VALUE(r_authorized) TYPE abap_bool.

    METHODS _get_source_code
      IMPORTING
        i_function_module TYPE rs38l_fnam
      EXPORTING
        e_error           TYPE string
        e_source          TYPE string.

    METHODS _get_error
      IMPORTING
                i_s_response   TYPE sadt_rest_response
      RETURNING VALUE(r_error) TYPE string.

    METHODS _get_properties
      IMPORTING
        i_function_module TYPE rs38l_fnam
      EXPORTING
        e_error_message   TYPE string
        e_s_func_data     TYPE cl_fb_adt_res_func_base=>func_data_xml.

    METHODS _set_properties
      IMPORTING
        i_function_module   TYPE rs38l_fnam
        i_s_func_data       TYPE cl_fb_adt_res_func_base=>func_data_xml
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_success           TYPE abap_bool
        e_error_description TYPE string.

    METHODS _get_function_group
      IMPORTING
                i_function_module       TYPE rs38l_fnam
      RETURNING VALUE(r_function_group) TYPE rs38l_area.

    METHODS _get_uri
      IMPORTING
                i_function_module TYPE rs38l_fnam
      RETURNING VALUE(r_uri)      TYPE string.

    METHODS _lock
      IMPORTING
        i_function_module TYPE rs38l_fnam
      EXPORTING
        e_error           TYPE string.

    METHODS _unlock
      IMPORTING
        i_function_module TYPE rs38l_fnam.

    METHODS _is_active
      IMPORTING
                i_function_module  TYPE rs38l_fnam
      RETURNING VALUE(r_is_active) TYPE abap_bool.

    METHODS _get_checklist_messages
      IMPORTING
                io_checklist      TYPE REF TO cl_wb_checklist
      RETURNING VALUE(r_messages) TYPE string.

    METHODS _deserialize_check_run_reports
      IMPORTING
        i_xml                TYPE xstring
      EXPORTING
        et_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

ENDCLASS.



CLASS ycl_aai_fc_func_module_tools IMPLEMENTATION.

  METHOD read.

    DATA l_function_module TYPE rs38l_fnam.

    l_function_module = to_upper( condense( i_function_module ) ).

    SELECT SINGLE funcname, fmode, utask
      FROM tfdir
      WHERE funcname = @l_function_module
      INTO @DATA(ls_tfdir).

    IF sy-subrc <> 0.
      r_response = |Function Module { l_function_module } not found.|.
      RETURN.
    ENDIF.

    IF me->_is_authorized( l_function_module ) = abap_false.
      r_response = |No authorization to read the function module { l_function_module } source code.|.
      RETURN.
    ENDIF.

    "The source code is returned in the format expected by the update, including the inactive changes
    me->_get_source_code(
      EXPORTING
        i_function_module = l_function_module
      IMPORTING
        e_error           = DATA(l_error)
        e_source          = DATA(l_source)
    ).

    IF l_error IS NOT INITIAL.
      r_response = |The source code of function module { l_function_module } could not be read. { l_error }|.
      RETURN.
    ENDIF.

    SELECT spras, stext
      FROM tftit
      WHERE funcname = @l_function_module
      INTO TABLE @DATA(lt_tftit).

    DATA(l_description) = VALUE #( lt_tftit[ spras = sy-langu ]-stext DEFAULT VALUE #( lt_tftit[ 1 ]-stext OPTIONAL ) ).

    DATA(l_type) = COND string( WHEN ls_tfdir-fmode IS NOT INITIAL THEN `Remote-Enabled Module (RFC)`
                                WHEN ls_tfdir-utask IS NOT INITIAL THEN `Update Module`
                                ELSE `Regular Function Module` ).

    r_response = |Function Module: { l_function_module }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Description: { l_description }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Function Group: { me->_get_function_group( l_function_module ) }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Type: { l_type }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```abap|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_source }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```|.

  ENDMETHOD.

  METHOD search.

    DATA: l_name              TYPE string,
          l_short_description TYPE string,
          l_description       TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT b~funcname AS name, b~area
      FROM tadir AS a INNER JOIN enlfdir AS b
      ON b~area = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag <> @abap_true
      ORDER BY b~area, b~funcname
      INTO TABLE @DATA(lt_objects).                     "#EC CI_GENBUFF #EC CI_BUFFJOIN

    IF sy-subrc <> 0.
      r_response = |No function module found in package { l_package }.|.
      RETURN.
    ENDIF.

    SELECT funcname AS name, spras, stext AS text
      FROM tftit
      FOR ALL ENTRIES IN @lt_objects
      WHERE funcname = @lt_objects-name
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF

    SORT lt_texts BY name spras.

    l_name = |*{ condense( i_function_module ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_objects ASSIGNING FIELD-SYMBOL(<ls_object>).

      IF i_function_module IS NOT INITIAL AND NOT <ls_object>-name CP l_name.
        CONTINUE.
      ENDIF.

      "Description in the logon language or, if there is none, in any other language
      l_description = VALUE #( lt_texts[ name = <ls_object>-name spras = sy-langu ]-text
                               DEFAULT VALUE #( lt_texts[ name = <ls_object>-name ]-text OPTIONAL ) ).

      IF i_short_description IS NOT INITIAL AND NOT l_description CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_response = |{ r_response }Function Module: { <ls_object>-name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { l_description }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Function Group: { <ls_object>-area }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No function module matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD create.

    DATA: ls_request   TYPE sadt_rest_request,
          ls_response  TYPE sadt_rest_response,
          ls_func_data TYPE cl_fb_adt_res_func_base=>func_data_xml.

    DATA: l_function_module TYPE rs38l_fnam,
          l_function_group  TYPE rs38l_area.

    l_function_module = to_upper( condense( i_function_module ) ).

    l_function_group = to_upper( condense( i_function_group ) ).

    IF l_function_module IS INITIAL.
      r_response = |The function module was not created. The function module name is missing.|.
      RETURN.
    ENDIF.

    "SAP does not validate the name in this request. Objects with invalid names would be created
    IF NOT matches( val = l_function_module regex = '(/[A-Z0-9_]+/)?[A-Z0-9_]+' ).
      r_response = |Function Module { l_function_module } was not created. The name is invalid. Only letters, digits, underscores and a namespace (/NAMESPACE/) are allowed.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tfdir
      WHERE funcname = @l_function_module
      INTO @DATA(l_exists).

    IF sy-subrc = 0.
      r_response = |Function Module { l_function_module } already exists in function group { me->_get_function_group( l_function_module ) }.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group
        AND delflag <> @abap_true
      INTO @DATA(l_group_exists).

    IF sy-subrc <> 0.
      r_response = |Function Module { l_function_module } was not created. Function Group { l_function_group } not found.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ mc_uri }?corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    REPLACE '&1' IN ls_request-request_line-uri WITH cl_http_utility=>escape_url( to_lower( l_function_group ) ).

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.functions.fmodules.v2+xml' ) ).

    ls_func_data-description = i_short_description.
    ls_func_data-language = sy-langu.
    ls_func_data-name = l_function_module.
    ls_func_data-type = 'FUGR/FF' ##NO_TEXT.

    TRY.

        CALL TRANSFORMATION st_fb_adt_func
          SOURCE
            func_data = ls_func_data
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.

        r_response = |An error occurred while creating the function module { l_function_module }.|.

        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    DATA(l_error) = me->_get_error( ls_response ).

    IF l_error IS NOT INITIAL.
      r_response = |Function Module { l_function_module } was not created. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Function Module { l_function_module } created successfully!|.

  ENDMETHOD.

  METHOD update.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    DATA l_function_module TYPE rs38l_fnam.

    l_function_module = to_upper( condense( i_function_module ) ).

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    DATA(l_function_group) = me->_get_function_group( l_function_module ).

    IF l_function_group IS INITIAL.
      r_response = |Function Module { l_function_module } not found.|.
      RETURN.
    ENDIF.

    SELECT SINGLE genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group
      INTO @DATA(l_genflag).

    IF l_genflag IS NOT INITIAL.
      r_response = |Function Module { l_function_module } was not updated. Generated function groups are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF i_source IS INITIAL.
      r_response = |Function Module { l_function_module } was not updated. The source code is empty.|.
      RETURN.
    ENDIF.

    me->_lock(
      EXPORTING
        i_function_module = l_function_module
      IMPORTING
        e_error           = DATA(l_lock_error)
    ).

    IF l_lock_error IS NOT INITIAL.
      r_response = |Function Module { l_function_module } was not updated. { l_lock_error }|.
      RETURN.
    ENDIF.

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ me->_get_uri( l_function_module ) }/source/main?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'text/plain, application/vnd.sap.adt.checkmessages+xml' )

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

      me->_unlock( l_function_module ).

      r_response = |Function Module { l_function_module } was not updated. { l_error }|.

      RETURN.

    ENDIF.

    IF i_short_description IS NOT INITIAL.

      me->_get_properties(
        EXPORTING
          i_function_module = l_function_module
        IMPORTING
          e_error_message   = DATA(l_error_description)
          e_s_func_data     = DATA(ls_func_data)
      ).

      "Without the current properties, the update would overwrite them with initial values
      IF l_error_description IS INITIAL.

        ls_func_data-description = i_short_description.

        me->_set_properties(
          EXPORTING
            i_function_module   = l_function_module
            i_transport_request = i_transport_request
            i_s_func_data       = ls_func_data
          IMPORTING
            e_error_description = l_error_description
        ).

      ENDIF.

      IF l_error_description IS NOT INITIAL.

        me->_unlock( l_function_module ).

        r_response = |Function Module { l_function_module } source code updated but the description was not. Error: { l_error_description }|.

        RETURN.

      ENDIF.

    ENDIF.

    me->_unlock( l_function_module ).

    r_response = |Function Module { l_function_module } updated successfully!|.

  ENDMETHOD.

  METHOD check_syntax.

    DATA lt_checkrun_objects TYPE seu_adt_check_run_objects.

    DATA ls_request  TYPE sadt_rest_request.
    DATA ls_response TYPE sadt_rest_response.

    FREE r_response.

    FREE me->_t_check_run_reports.

    DATA(l_function_module) = i_function_module.

    l_function_module = to_upper( condense( l_function_module ) ).

    DATA(l_function_group) = me->_get_function_group( l_function_module ).

    IF l_function_group IS INITIAL.
      r_response = |Function Module { l_function_module } not found.|.
      RETURN.
    ENDIF.

    DATA(l_uri) = |{ replace( val = mc_uri sub = '&1' with = cl_http_utility=>escape_url( to_lower( condense( l_function_group ) ) ) ) }/{ cl_http_utility=>escape_url( to_lower( l_function_module ) ) }|.

    ls_request-request_line-method = 'POST'.
    ls_request-request_line-uri = '/sap/bc/adt/checkruns?reporters=abapCheckRun'.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.checkobjects+xml' )   ).

    lt_checkrun_objects = VALUE #( ( object_reference-uri = l_uri
                                     version = 'inactive' ) ).

    TRY.

        CALL TRANSFORMATION sadt_check_run_objects
          SOURCE
            checkrunobjects = lt_checkrun_objects
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.
        r_response = |The syntax check of function module { l_function_module } could not be executed.|.
        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    IF condense( ls_response-status_line-status_code ) <> '200'.
      r_response = |The syntax check of function module { l_function_module } could not be executed: { ls_response-status_line-status_code } { ls_response-status_line-reason_phrase }|.
      RETURN.
    ENDIF.

    me->_deserialize_check_run_reports(
      EXPORTING
        i_xml                = ls_response-message_body
      IMPORTING
        et_check_run_reports = me->_t_check_run_reports
    ).

    IF me->_t_check_run_reports IS INITIAL.
      r_response = |The syntax check of function module { l_function_module } returned no report. The result is unknown.|.
      RETURN.
    ENDIF.

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_report>)
      WHERE status <> if_adt_check_run_response=>c_s_check_run_status-processed.
      r_response = |The syntax check of function module { l_function_module } was not processed: { <ls_report>-status_text }|.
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

        "The whole function group is checked, so that messages can refer to other objects
        DATA(l_object_uri) = substring_before( val = |{ <ls_result>-uri }#| sub = '#' ).

        IF to_lower( l_object_uri ) <> to_lower( l_uri ) AND
           to_lower( l_object_uri ) <> to_lower( |{ l_uri }/source/main| ).
          r_response = |{ r_response }Object: { l_object_uri }{ cl_abap_char_utilities=>newline }|.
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
      r_response = |The function module { l_function_module } has no syntax errors.|.
    ENDIF.

  ENDMETHOD.

  METHOD activate.

    DATA: lt_objects   TYPE STANDARD TABLE OF dwinactiv,
          ls_object    TYPE dwinactiv,
          lv_no_force  TYPE boole_d,
          lo_checklist TYPE REF TO cl_wb_checklist.

    DATA(l_function_module) = i_function_module.

    l_function_module = to_upper( condense( l_function_module ) ).

    SELECT SINGLE @abap_true
      FROM tfdir
      WHERE funcname = @l_function_module
      INTO @DATA(l_exists).

    IF sy-subrc <> 0.
      r_response = |Function Module { l_function_module } not found.|.
      RETURN.
    ENDIF.

    "SAP cancels the activation if there is nothing to activate
    IF me->_is_active( l_function_module ) = abap_true.
      r_response = |Function Module { l_function_module } is already active.|.
      RETURN.
    ENDIF.

    DATA(l_uri_part) = |/fmodules/{ to_lower( cl_http_utility=>escape_url( to_lower( l_function_module ) ) ) }/|.

    DATA(l_has_errors) = abap_false.
    DATA(l_has_messages) = abap_false.

    DATA(l_check_response) = me->check_syntax( l_function_module ).

    IF me->_t_check_run_reports IS INITIAL.
      l_has_messages = abap_true. "The check could not be executed
    ENDIF.

    "Only errors in the function module itself are rejected here. The whole function group is checked, so that
    "SAP decides about errors in other objects. Warnings are returned together with the result
    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_check_run_report>).

      LOOP AT <ls_check_run_report>-results ASSIGNING FIELD-SYMBOL(<ls_result>).

        l_has_messages = abap_true.

        IF <ls_result>-type CA 'AEX' AND
           to_lower( |{ substring_before( val = |{ <ls_result>-uri }#| sub = '#' ) }/| ) CS l_uri_part.
          l_has_errors = abap_true.
        ENDIF.

      ENDLOOP.

    ENDLOOP.

    IF l_has_errors = abap_true.
      r_response = |Error(s) found while activating the function module { l_function_module }.{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      RETURN.
    ENDIF.

    ls_object-object   = me->mc_object_function.
    ls_object-obj_name = l_function_module.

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

      r_response = |Error while activating the function module { l_function_module }.|.

      IF sy-msgid IS NOT INITIAL.
        MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
          WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4
          INTO DATA(l_activation_message).
        r_response = |{ r_response } { l_activation_message }|.
      ENDIF.

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ me->_get_checklist_messages( lo_checklist ) }|.

      IF l_has_messages = abap_true.
        r_response = |{ r_response }{ l_check_response }|.
      ENDIF.

      "A function module cannot be activated alone if the function group contains other new function modules
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }If the function group contains other function modules that were never activated, activate the function group instead.|.

      RETURN.

    ENDIF.

    IF me->_is_active( l_function_module ) = abap_true.

      r_response = |Function Module { l_function_module } activated.|.

      IF l_has_messages = abap_true.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |Function Module { l_function_module } was not activated.{ cl_abap_char_utilities=>newline }|.

    IF l_has_messages = abap_true.
      r_response = |{ r_response }{ l_check_response }|.
    ENDIF.

    r_response = |{ r_response }{ me->_get_checklist_messages( lo_checklist ) }|.

  ENDMETHOD.

  METHOD _is_authorized.

    "Mode ('INSERT','MODIFY','SHOW','FREE')

    r_authorized = abap_true.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                     = i_mode
        object                   = to_upper( condense( i_function_module ) )
        object_class             = mc_object_function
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

  METHOD _get_source_code.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error, e_source.

    DATA(l_function_group) = me->_get_function_group( i_function_module ).

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_module ) ) ) }/source/main|.
    ls_request-request_line-version = 'HTTP/1.1'.

    REPLACE '&1' IN ls_request-request_line-uri WITH cl_http_utility=>escape_url( to_lower( condense( l_function_group ) ) ).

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

  METHOD _get_function_group.

    CLEAR r_function_group.

    DATA(l_function_module) = to_upper( condense( i_function_module ) ).

    SELECT SINGLE funcname, pname, include
      FROM tfdir
      WHERE funcname = @l_function_module
      INTO @DATA(ls_tfdir).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    CALL FUNCTION 'FUNCTION_INCLUDE_CONCATENATE'
      CHANGING
        program                  = ls_tfdir-pname
        complete_area            = r_function_group
      EXCEPTIONS
        not_enough_input         = 0
        no_function_pool         = 0
        delimiter_wrong_position = 0
        OTHERS                   = 0.

  ENDMETHOD.

  METHOD _get_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_s_func_data, e_error_message.

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = me->_get_uri( i_function_module ).
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.functions.fmodules.v2+xml' ) ).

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

        CALL TRANSFORMATION st_fb_adt_func
          SOURCE XML ls_response-message_body
          RESULT func_data = e_s_func_data.

      CATCH cx_transformation_error INTO DATA(lo_ex).
        CLEAR e_s_func_data.
        e_error_message = lo_ex->get_text( ).
    ENDTRY.

  ENDMETHOD.

  METHOD _set_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error_description,
           e_success.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ me->_get_uri( i_function_module ) }?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )

                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.functions.fmodules.v2+xml' ) ).

    TRY.

        CALL TRANSFORMATION st_fb_adt_func
          SOURCE func_data = i_s_func_data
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

  METHOD _lock.

    DATA: ls_request     TYPE sadt_rest_request,
          ls_response    TYPE sadt_rest_response,
          ls_lock_result TYPE sadt_object_lock_result2.

    CLEAR: e_error, me->_lock_handle.

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->_get_uri( i_function_module ) }?_action=LOCK&accessMode=MODIFY|.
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
      e_error = |The function module could not be locked.|.
      RETURN.
    ENDIF.

    me->_lock_handle = ls_lock_result-lock_handle.

    IF ls_lock_result-modification_support = if_adt_lock_result=>co_mod_support_logged_only.

      me->_unlock( i_function_module ).

      CLEAR me->_lock_handle.

      e_error = |Changing it would be a modification without the Modification Assistant.|.

    ENDIF.

  ENDMETHOD.

  METHOD _unlock.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->_get_uri( i_function_module ) }?_action=UNLOCK&lockHandle={ me->_lock_handle }| ##NO_TEXT.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

  ENDMETHOD.

  METHOD _get_uri.

    DATA(l_function_group) = me->_get_function_group( i_function_module ).

    r_uri = replace( val  = mc_uri
                     sub  = '&1'
                     with = cl_http_utility=>escape_url( to_lower( condense( l_function_group ) ) ) ).

    r_uri = |{ r_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_module ) ) ) }|.

  ENDMETHOD.

  METHOD _is_active.

    DATA: lt_messages TYPE STANDARD TABLE OF sprot_u WITH DEFAULT KEY,
          lt_e071     TYPE STANDARD TABLE OF e071 WITH DEFAULT KEY.

    DATA ls_e071 TYPE e071.

    ls_e071-object   = mc_object_function.
    ls_e071-obj_name = to_upper( condense( i_function_module ) ).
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

  METHOD _get_checklist_messages.

    CLEAR r_messages.

    IF io_checklist IS NOT BOUND.
      RETURN.
    ENDIF.

    io_checklist->get_error_messages(
      IMPORTING
        p_error_tab = DATA(lt_errors)                 " Error Message Table
    ).

    LOOP AT lt_errors ASSIGNING FIELD-SYMBOL(<ls_error>).

      "Not all messages have a message ID, e.g. syntax errors
      DATA(l_message) = condense( concat_lines_of( table = <ls_error>-mtext sep = ` ` ) ).

      IF l_message IS INITIAL AND <ls_error>-message-msgid IS NOT INITIAL.

        MESSAGE ID <ls_error>-message-msgid
          TYPE <ls_error>-message-msgty
          NUMBER <ls_error>-message-msgno
          WITH <ls_error>-message-msgv1
               <ls_error>-message-msgv2
               <ls_error>-message-msgv3
               <ls_error>-message-msgv4
          INTO l_message.

      ENDIF.

      IF l_message IS INITIAL.
        CONTINUE.
      ENDIF.

      IF <ls_error>-object_text IS NOT INITIAL.
        l_message = |{ <ls_error>-object_text }: { l_message }|.
      ENDIF.

      r_messages = |{ r_messages }{ l_message }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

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

  METHOD if_oo_adt_classrun~main.

    DATA l_response TYPE string.
    DATA l_source TYPE string.

    DATA(l_create) = abap_false.
    DATA(l_read) = abap_false.
    DATA(l_search) = abap_false.
    DATA(l_update) = abap_false.
    DATA(l_check) = abap_false.
    DATA(l_activate) = abap_true.
    DATA(l_get_function_group) = abap_false.
    DATA(l_get_source_code) = abap_false.
    DATA(l_get_properties) = abap_false.


    CASE abap_true.

      WHEN l_create.

        l_response = me->create(
                       i_function_module   = 'Z_F_YAAI_FC_TST1_2'
                       i_short_description = 'ADT API Test'
                       i_function_group    = 'ZFG_YAAI_FC_TST1'
                       i_transport_request = 'NPLK900125'
                     ).

      WHEN l_read.

        l_response = me->read(
          EXPORTING
            i_function_module = 'RPY_FUNCTIONMODULE_READ_NEW'
        ).

      WHEN l_search.

        l_response = me->search(
                       i_package           = '$TMP'
*                       i_function_module   =
*                       i_short_description =
                     ).

      WHEN l_update.

        l_source = 'FUNCTION Z_F_YAAI_FC_TST1_2'.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }  IMPORTING|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }    i1 TYPE i|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }    i2 TYPE string|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }  EXPORTING|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }    e1 TYPE i.|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }    e1 = i1.|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }|.
        l_source = |{ l_source }{ cl_abap_char_utilities=>newline }ENDFUNCTION.|.

        l_response = me->update(
                       i_function_module   = 'Z_F_YAAI_FC_TST1_2'
*                       i_short_description =
                       i_transport_request = 'NPLK900125'
                       i_source            = l_source
                     ).

      WHEN l_get_function_group.

        DATA(l_fg) = me->_get_function_group( i_function_module = 'Z_F_YAAI_FC_TST1_1' ).

        l_response = l_fg.


      WHEN l_get_source_code.

        me->_get_source_code(
          EXPORTING
            i_function_module = 'Z_F_YAAI_FC_TST1_1'
          IMPORTING
            e_source          = l_response
        ).

      WHEN l_get_properties.

        me->_get_properties(
          EXPORTING
            i_function_module = 'Z_F_YAAI_FC_TST1_1'
          IMPORTING
            e_error_message   = DATA(l_error_message)
            e_s_func_data     = DATA(ls_func_data)
        ).

        IF l_error_message IS INITIAL.
          l_response = ls_func_data-description.
        ELSE.
          l_response = l_error_message.
        ENDIF.

      WHEN l_check.

        l_response = me->check_syntax(
          EXPORTING
            i_function_module = 'Z_F_YAAI_FC_TST1_1'
        ).

      WHEN l_activate.

        l_response = me->activate(
          EXPORTING
            i_function_module = 'Z_F_YAAI_FC_TST1_1'
        ).

    ENDCASE.

    out->write( l_response ).

  ENDMETHOD.

ENDCLASS.
