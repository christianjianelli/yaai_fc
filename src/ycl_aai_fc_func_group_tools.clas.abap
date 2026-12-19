CLASS ycl_aai_fc_func_group_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'FUGR',
               mc_uri    TYPE string      VALUE '/sap/bc/adt/functions/groups'.

    METHODS read
      IMPORTING
                i_function_group_name TYPE rs38l_area
      RETURNING VALUE(r_response)     TYPE string.

    METHODS search
      IMPORTING
                i_package             TYPE packname
                i_function_group_name TYPE rs38l_area OPTIONAL
                i_short_description   TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)     TYPE string.

    METHODS create
      IMPORTING
                i_function_group_name TYPE rs38l_area
                i_short_description   TYPE as4text
                i_transport_request   TYPE yde_aai_fc_transport_request
                i_package             TYPE packname
      RETURNING VALUE(r_response)     TYPE string.

    METHODS update
      IMPORTING
                i_function_group_name TYPE rs38l_area
                i_short_description   TYPE as4text
                i_transport_request   TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)     TYPE string.

    METHODS check_syntax
      IMPORTING
                i_function_group_name TYPE rs38l_area
      RETURNING VALUE(r_response)     TYPE string.

    METHODS activate
      IMPORTING
                i_function_group_name TYPE rs38l_area
      RETURNING VALUE(r_response)     TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES ty_inactive_objects_t TYPE STANDARD TABLE OF dwinactiv WITH DEFAULT KEY.

    DATA _t_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    DATA _lock_handle TYPE string.

    METHODS _get_source_code
      IMPORTING
        i_function_group_name TYPE rs38l_area
      EXPORTING
        e_error               TYPE string
        e_source              TYPE string.

    METHODS _get_error
      IMPORTING
                i_s_response   TYPE sadt_rest_response
      RETURNING VALUE(r_error) TYPE string.

    METHODS _get_properties
      IMPORTING
        i_function_group_name TYPE rs38l_area
      EXPORTING
        e_error_message       TYPE string
        e_s_fugr_data         TYPE cl_fb_adt_res_fugr=>ty_fugr_data.

    METHODS _set_properties
      IMPORTING
        i_function_group_name TYPE rs38l_area
        i_s_fugr_data         TYPE cl_fb_adt_res_fugr=>ty_fugr_data
        i_transport_request   TYPE yde_aai_fc_transport_request
      EXPORTING
        e_success             TYPE abap_bool
        e_error_description   TYPE string.

    METHODS _lock
      IMPORTING
        i_function_group_name TYPE rs38l_area
      EXPORTING
        e_error               TYPE string.

    METHODS _unlock
      IMPORTING
        i_function_group_name TYPE rs38l_area.

    METHODS _get_inactive_objects
      IMPORTING
                i_function_group_name TYPE rs38l_area
      RETURNING VALUE(rt_objects)     TYPE ty_inactive_objects_t.

    METHODS _get_checklist_messages
      IMPORTING
                io_checklist      TYPE REF TO cl_wb_checklist
      RETURNING VALUE(r_messages) TYPE string.

    METHODS _deserialize_check_run_reports
      IMPORTING
        i_xml                TYPE xstring
      EXPORTING
        et_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    METHODS _is_authorized
      IMPORTING
                i_function_group_name TYPE rs38l_area
                i_mode                TYPE csequence DEFAULT 'SHOW'
      RETURNING VALUE(r_authorized)   TYPE abap_bool.

ENDCLASS.



CLASS ycl_aai_fc_func_group_tools IMPLEMENTATION.

  METHOD read.

    DATA(l_function_group_name) = i_function_group_name.

    l_function_group_name = to_upper( condense( l_function_group_name ) ).

    SELECT SINGLE devclass
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group_name
        AND delflag <> @abap_true
      INTO @DATA(l_package).

    IF sy-subrc <> 0.
      r_response = |Function Group { l_function_group_name } not found.|.
      RETURN.
    ENDIF.

    IF me->_is_authorized( l_function_group_name ) = abap_false.
      r_response = |No authorization to read the function group { l_function_group_name } source code.|.
      RETURN.
    ENDIF.

    me->_get_source_code(
      EXPORTING
        i_function_group_name = l_function_group_name
      IMPORTING
        e_error               = DATA(l_error)
        e_source              = DATA(l_source)
    ).

    IF l_error IS NOT INITIAL.
      r_response = |The source code of function group { l_function_group_name } could not be read. { l_error }|.
      RETURN.
    ENDIF.

    me->_get_properties(
      EXPORTING
        i_function_group_name = l_function_group_name
      IMPORTING
        e_s_fugr_data         = DATA(ls_fugr_data)
    ).

    r_response = |Function Group: { l_function_group_name }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Description: { ls_fugr_data-description }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Package: { l_package }|.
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

    SELECT obj_name AS name
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND devclass = @l_package
        AND delflag <> @abap_true
      ORDER BY obj_name
      INTO TABLE @DATA(lt_objects).                     "#EC CI_GENBUFF

    IF sy-subrc <> 0.
      r_response = |No function group found in package { l_package }.|.
      RETURN.
    ENDIF.

    SELECT a~obj_name AS name, b~spras, b~areat AS text
      FROM tadir AS a INNER JOIN tlibt AS b
      ON b~area = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag <> @abap_true
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF #EC CI_BUFFJOIN

    SORT lt_texts BY name spras.

    l_name = |*{ condense( i_function_group_name ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_objects ASSIGNING FIELD-SYMBOL(<ls_object>).

      IF i_function_group_name IS NOT INITIAL AND NOT <ls_object>-name CP l_name.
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

      r_response = |{ r_response }Function Group: { <ls_object>-name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { l_description }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No function group matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD create.

    DATA: ls_request   TYPE sadt_rest_request,
          ls_response  TYPE sadt_rest_response,
          ls_fugr_data TYPE cl_fb_adt_res_fugr=>ty_fugr_data.

    DATA(l_function_group_name) = i_function_group_name.

    l_function_group_name = to_upper( condense( l_function_group_name ) ).

    IF l_function_group_name IS INITIAL.
      r_response = |The function group was not created. The function group name is missing.|.
      RETURN.
    ENDIF.

    "SAP does not validate the name in this request. Objects with invalid names would be created
    IF NOT matches( val = l_function_group_name regex = '(/[A-Z0-9_]+/)?[A-Z0-9_]+' ).
      r_response = |Function Group { l_function_group_name } was not created. The name is invalid. Only letters, digits, underscores and a namespace (/NAMESPACE/) are allowed.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group_name
        AND delflag <> @abap_true
      INTO @DATA(l_exists).

    IF sy-subrc = 0.
      r_response = |Function Group { l_function_group_name } already exists.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ mc_uri }?corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.functions.groups.v2+xml' ) ).

    ls_fugr_data-description = i_short_description.
    ls_fugr_data-language = sy-langu.
    ls_fugr_data-name = l_function_group_name.
    ls_fugr_data-type = 'FUGR/F' ##NO_TEXT.
    ls_fugr_data-responsible = sy-uname.
    ls_fugr_data-master_system = sy-sysid.
    ls_fugr_data-master_language = sy-langu.
    ls_fugr_data-package_ref-name = to_upper( condense( i_package ) ).

    TRY.

        CALL TRANSFORMATION st_fb_adt_fugr
          SOURCE
            fugr_data = ls_fugr_data
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.

        r_response = |An error occurred while creating the function group { l_function_group_name }.|.

        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    DATA(l_error) = me->_get_error( ls_response ).

    IF l_error IS NOT INITIAL.
      r_response = |Function Group { l_function_group_name } was not created. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Function Group { l_function_group_name } created successfully!|.

  ENDMETHOD.

  METHOD update.

    DATA(l_function_group_name) = i_function_group_name.

    l_function_group_name = to_upper( condense( l_function_group_name ) ).

    SELECT SINGLE genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group_name
        AND delflag <> @abap_true
      INTO @DATA(l_genflag).

    IF sy-subrc <> 0.
      r_response = |Function Group { l_function_group_name } not found.|.
      RETURN.
    ENDIF.

    IF l_genflag IS NOT INITIAL.
      r_response = |Function Group { l_function_group_name } was not updated. Generated function groups are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    "Only the description can be updated
    IF i_short_description IS INITIAL.
      r_response = |Function Group { l_function_group_name } was not updated. The short description is empty.|.
      RETURN.
    ENDIF.

    me->_lock(
      EXPORTING
        i_function_group_name = l_function_group_name
      IMPORTING
        e_error               = DATA(l_error)
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Function Group { l_function_group_name } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    me->_get_properties(
      EXPORTING
        i_function_group_name = l_function_group_name
      IMPORTING
        e_error_message       = l_error
        e_s_fugr_data         = DATA(ls_fugr_data)
    ).

    "Without the current properties, the update would overwrite them with initial values
    IF l_error IS INITIAL.

      ls_fugr_data-description = i_short_description.

      me->_set_properties(
        EXPORTING
          i_function_group_name = l_function_group_name
          i_s_fugr_data         = ls_fugr_data
          i_transport_request   = i_transport_request
        IMPORTING
          e_error_description   = l_error
      ).

    ENDIF.

    me->_unlock( l_function_group_name ).

    IF l_error IS NOT INITIAL.
      r_response = |Function Group { l_function_group_name } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Function Group { l_function_group_name } updated successfully!|.

  ENDMETHOD.

  METHOD _get_source_code.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error, e_source.

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_group_name ) ) ) }/source/main|.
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

  METHOD _get_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_s_fugr_data, e_error_message.

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_group_name ) ) ) }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.functions.groups.v2+xml' ) ).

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

        CALL TRANSFORMATION st_fb_adt_fugr
          SOURCE XML ls_response-message_body
          RESULT fugr_data = e_s_fugr_data.

      CATCH cx_transformation_error INTO DATA(lo_ex).
        CLEAR e_s_fugr_data.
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
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_group_name ) ) ) }?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )

                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.functions.groups.v2+xml' ) ).

    TRY.

        CALL TRANSFORMATION st_fb_adt_fugr
          SOURCE fugr_data = i_s_fugr_data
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
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_group_name ) ) ) }?_action=LOCK&accessMode=MODIFY|.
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
      e_error = |The function group could not be locked.|.
      RETURN.
    ENDIF.

    me->_lock_handle = ls_lock_result-lock_handle.

    IF ls_lock_result-modification_support = if_adt_lock_result=>co_mod_support_logged_only.

      me->_unlock( i_function_group_name ).

      CLEAR me->_lock_handle.

      e_error = |Changing it would be a modification without the Modification Assistant.|.

    ENDIF.

  ENDMETHOD.

  METHOD _unlock.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->mc_uri }/{ cl_http_utility=>escape_url( to_lower( condense( i_function_group_name ) ) ) }?_action=UNLOCK&lockHandle={ me->_lock_handle }| ##NO_TEXT.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

  ENDMETHOD.

  METHOD _get_inactive_objects.

    DATA lt_e071 TYPE STANDARD TABLE OF e071 WITH DEFAULT KEY.

    CLEAR rt_objects.

    lt_e071 = VALUE #( ( object = mc_object obj_name = to_upper( condense( i_function_group_name ) ) ) ).

    "With suppress_protocol, the inactive objects are returned instead of messages
    CALL FUNCTION 'RS_INACTIVE_OBJECTS_WARNING'
      EXPORTING
        suppress_protocol         = abap_true
        with_program_includes     = abap_false
        suppress_dictionary_check = abap_false
      TABLES
        p_e071                    = lt_e071
        p_dwinactiv               = rt_objects.

  ENDMETHOD.

  METHOD check_syntax.

    DATA lt_checkrun_objects TYPE seu_adt_check_run_objects.

    DATA lt_source TYPE STANDARD TABLE OF string.

    DATA ls_request  TYPE sadt_rest_request.
    DATA ls_response TYPE sadt_rest_response.

    FREE r_response.

    FREE me->_t_check_run_reports.

    DATA(l_function_group_name) = i_function_group_name.

    l_function_group_name = to_upper( condense( l_function_group_name ) ).

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group_name
        AND delflag <> @abap_true
      INTO @DATA(l_exists).

    IF sy-subrc <> 0.
      r_response = |Function Group { l_function_group_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_uri) = |{ mc_uri }/{ cl_http_utility=>escape_url( to_lower( l_function_group_name ) ) }|.

    "The main program of /NAMESPACE/GROUP is /NAMESPACE/SAPLGROUP
    DATA(l_offset) = find( val = l_function_group_name sub = '/' occ = -1 ) + 1.

    DATA(l_main_program) = CONV progname( |{ substring( val = l_function_group_name len = l_offset ) }SAPL{ substring( val = l_function_group_name off = l_offset ) }| ).

    "The check of the main program does not fall back to the active version. Without an inactive
    "version, SAP would check an empty source code and report a missing REPORT statement.
    READ REPORT l_main_program INTO lt_source STATE 'I'.

    DATA(l_version) = COND string( WHEN sy-subrc = 0 THEN `inactive` ELSE `active` ).

    ls_request-request_line-method = 'POST'.
    ls_request-request_line-uri = '/sap/bc/adt/checkruns?reporters=abapCheckRun'.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.checkobjects+xml' )   ).

    lt_checkrun_objects = VALUE #( ( object_reference-uri = l_uri
                                     version = l_version ) ).

    TRY.

        CALL TRANSFORMATION sadt_check_run_objects
          SOURCE
            checkrunobjects = lt_checkrun_objects
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.
        r_response = |The syntax check of function group { l_function_group_name } could not be executed.|.
        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    IF condense( ls_response-status_line-status_code ) <> '200'.
      r_response = |The syntax check of function group { l_function_group_name } could not be executed: { ls_response-status_line-status_code } { ls_response-status_line-reason_phrase }|.
      RETURN.
    ENDIF.

    me->_deserialize_check_run_reports(
      EXPORTING
        i_xml                = ls_response-message_body
      IMPORTING
        et_check_run_reports = me->_t_check_run_reports
    ).

    IF me->_t_check_run_reports IS INITIAL.
      r_response = |The syntax check of function group { l_function_group_name } returned no report. The result is unknown.|.
      RETURN.
    ENDIF.

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_report>)
      WHERE status <> if_adt_check_run_response=>c_s_check_run_status-processed.
      r_response = |The syntax check of function group { l_function_group_name } was not processed: { <ls_report>-status_text }|.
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
      r_response = |The function group { l_function_group_name } has no syntax errors.|.
    ENDIF.

  ENDMETHOD.

  METHOD activate.

    DATA: lt_objects   TYPE ty_inactive_objects_t,
          lv_no_force  TYPE boole_d,
          lo_checklist TYPE REF TO cl_wb_checklist.

    DATA(l_function_group_name) = i_function_group_name.

    l_function_group_name = to_upper( condense( l_function_group_name ) ).

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_function_group_name
        AND delflag <> @abap_true
      INTO @DATA(l_exists).

    IF sy-subrc <> 0.
      r_response = |Function Group { l_function_group_name } not found.|.
      RETURN.
    ENDIF.

    "All inactive objects of the function group are activated (main program, includes, function modules, ...)
    lt_objects = me->_get_inactive_objects( l_function_group_name ).

    IF lt_objects IS INITIAL.
      r_response = |Function Group { l_function_group_name } is already active.|.
      RETURN.
    ENDIF.

    "Objects changed by other users are not activated
    DELETE lt_objects WHERE uname <> sy-uname.

    IF lt_objects IS INITIAL.
      r_response = |Function Group { l_function_group_name } was not activated. The inactive objects belong to other users.|.
      RETURN.
    ENDIF.

    DATA(l_has_errors) = abap_false.
    DATA(l_has_messages) = abap_false.

    DATA(l_check_response) = me->check_syntax( l_function_group_name ).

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
      r_response = |Error(s) found while activating the function group { l_function_group_name }.{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      RETURN.
    ENDIF.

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

      r_response = |Error while activating the function group { l_function_group_name }.|.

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

      RETURN.

    ENDIF.

    DATA(lt_inactive_objects) = me->_get_inactive_objects( l_function_group_name ).

    IF lt_inactive_objects IS INITIAL.

      r_response = |Function Group { l_function_group_name } activated.|.

      IF l_has_messages = abap_true.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_check_response }|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |Function Group { l_function_group_name } was not completely activated. Inactive objects:{ cl_abap_char_utilities=>newline }|.

    LOOP AT lt_inactive_objects ASSIGNING FIELD-SYMBOL(<ls_inactive_object>).
      r_response = |{ r_response }{ <ls_inactive_object>-object } { <ls_inactive_object>-obj_name } (user { <ls_inactive_object>-uname }){ cl_abap_char_utilities=>newline }|.
    ENDLOOP.

    IF l_has_messages = abap_true.
      r_response = |{ r_response }{ l_check_response }|.
    ENDIF.

    r_response = |{ r_response }{ me->_get_checklist_messages( lo_checklist ) }|.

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

  METHOD _is_authorized.

    "Mode ('INSERT','MODIFY','SHOW','FREE')

    r_authorized = abap_true.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                     = i_mode
        object                   = i_function_group_name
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

  METHOD if_oo_adt_classrun~main.

    DATA l_response TYPE string.

    DATA(l_read) = abap_false.
    DATA(l_search) = abap_false.
    DATA(l_create) = abap_false.
    DATA(l_check_syntax) = abap_true.
    DATA(l_activate) = abap_false.


    CASE abap_true.

      WHEN l_read.

        l_response = me->read(
          EXPORTING
            i_function_group_name = 'ZFG_DEBUG_ADT'
        ).

      WHEN l_search.

        l_response = me->search(
                       i_package             = 'Z001'
*                       i_function_group_name =
**                       i_short_description   =
                     ).

      WHEN l_create.

        l_response = me->create( i_function_group_name = 'ZFG_YAAI_FC_TST1'
                                 i_short_description   = 'Test create tool'
                                 i_transport_request   = 'NPLK900125'
                                 i_package             = 'Z001'
                               ).

      WHEN l_check_syntax.

        l_response = me->check_syntax( i_function_group_name = 'ZFG_DEBUG_ADT' ).

      WHEN l_activate.

        l_response = me->activate( i_function_group_name = 'ZFG_DEBUG_ADT' ).


    ENDCASE.

    out->write( l_response ).

  ENDMETHOD.
ENDCLASS.
