CLASS ycl_aai_fc_oo_class_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'CLAS',
               mc_uri    TYPE string      VALUE '/sap/bc/adt/oo/classes'.

    METHODS create
      IMPORTING
                i_class_name        TYPE yde_aai_fc_oo_class_name
                i_short_description TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_class_name      TYPE yde_aai_fc_oo_class_name
                i_include         TYPE string OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

    METHODS update
      IMPORTING
                i_class_name        TYPE yde_aai_fc_oo_class_name
                i_short_description TYPE as4text OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_source            TYPE string
      RETURNING VALUE(r_response)   TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_class_name        TYPE yde_aai_fc_oo_class_name OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_properties
      IMPORTING
                i_class_name      TYPE yde_aai_fc_oo_class_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS activate
      IMPORTING
                i_class_name      TYPE yde_aai_fc_oo_class_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS check_syntax
      IMPORTING
                i_class_name      TYPE yde_aai_fc_oo_class_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS get_current_transport_request
      IMPORTING
                i_class_name      TYPE yde_aai_fc_oo_class_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS is_supported
      IMPORTING
        i_class_name   TYPE yde_aai_fc_oo_class_name
      EXPORTING
        e_is_supported TYPE abap_bool
        e_response     TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    DATA _t_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    DATA _lock_handle TYPE string.

    METHODS _get_source_code
      IMPORTING
                i_class_name    TYPE yde_aai_fc_oo_class_name
                i_include       TYPE string OPTIONAL
      RETURNING VALUE(r_source) TYPE string.

    METHODS _lock
      IMPORTING
        i_class_name TYPE yde_aai_fc_oo_class_name
      EXPORTING
        e_error      TYPE string.

    METHODS _unlock
      IMPORTING
        i_class_name TYPE yde_aai_fc_oo_class_name.

    METHODS _get_line_and_column_from_uri
      IMPORTING
        i_uri    TYPE csequence
      EXPORTING
        e_line   TYPE i
        e_column TYPE i.

    METHODS _get_properties
      IMPORTING
        i_class_name    TYPE yde_aai_fc_oo_class_name
      EXPORTING
        e_error_message TYPE string
        e_s_abap_class  TYPE if_adt_oo_types=>ty_abap_class.

    METHODS _set_properties
      IMPORTING
        i_class_name        TYPE yde_aai_fc_oo_class_name
        i_s_abap_class      TYPE if_adt_oo_types=>ty_abap_class
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_success           TYPE abap_bool
        e_error_description TYPE string.

    METHODS _deserialize_check_run_reports
      IMPORTING
        i_xml                TYPE xstring
      EXPORTING
        et_check_run_reports TYPE if_adt_check_run_response=>gty_check_run_reports.

    METHODS _get_error
      IMPORTING
                i_s_response   TYPE sadt_rest_response
      RETURNING VALUE(r_error) TYPE string.

    METHODS _is_active
      IMPORTING
                i_class_name       TYPE yde_aai_fc_oo_class_name
      RETURNING VALUE(r_is_active) TYPE abap_bool.

ENDCLASS.



CLASS ycl_aai_fc_oo_class_tools IMPLEMENTATION.

  METHOD create.

    DATA: ls_request    TYPE sadt_rest_request,
          ls_response   TYPE sadt_rest_response,
          ls_abap_class TYPE if_adt_oo_types=>ty_abap_class.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ mc_uri }?corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    ls_abap_class-description = i_short_description.
    ls_abap_class-language = sy-langu.
    ls_abap_class-name = to_upper( condense( i_class_name ) ).
    ls_abap_class-type = 'CLAS/OC' ##NO_TEXT.
    ls_abap_class-responsible = sy-uname.
    ls_abap_class-master_system = sy-sysid.
    ls_abap_class-master_language = sy-langu.
    ls_abap_class-final = abap_true.
    ls_abap_class-visibility = 'public' ##NO_TEXT.
    ls_abap_class-package_ref-name = to_upper( condense( i_package ) ).

    TRY.

        CALL TRANSFORMATION class_transformation
          SOURCE
            abap_class = ls_abap_class
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.

        r_response = |An error occured while creating the class { i_class_name }.|.

        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    r_response = me->_get_error( ls_response ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    r_response = |Class { i_class_name } created successfully!|.

  ENDMETHOD.

  METHOD read.

    CLEAR r_response.

    DATA(l_class_name) = i_class_name.

    l_class_name =  to_upper( condense( l_class_name ) ).

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_class_name
        AND delflag <> @abap_true
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Class { l_class_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_include) = to_lower( condense( i_include ) ).

    IF l_include IS NOT INITIAL
      AND l_include <> if_adt_oo_types=>co_definitions_include
      AND l_include <> if_adt_oo_types=>co_implementations_include
      AND l_include <> if_adt_oo_types=>co_macros_include
      AND l_include <> if_adt_oo_types=>co_testclasses_include.

      r_response = |Invalid include { l_include }. Use definitions, implementations, macros or testclasses.|.

      RETURN.

    ENDIF.

    r_response = me->_get_source_code( i_class_name = i_class_name
                                       i_include    = l_include ).

    IF r_response IS INITIAL AND l_include IS NOT INITIAL.
      r_response = |The include { l_include } of class { l_class_name } is empty.|.
    ENDIF.

*    DATA: lo_result_obj_intf     TYPE REF TO if_oo_clif_source,
*          lo_object_source_class TYPE REF TO cl_oo_clif_source.
*
*    DATA: l_version TYPE if_adt_tools_core_types=>ty_object-version,
*          l_source  TYPE string.
*
*    l_version = if_adt_uri_query_parameters=>co_version_active.
*
*    lo_result_obj_intf = cl_oo_factory=>create_instance( )->create_clif_source(
*        clif_name = i_class_name
*        version   = cl_adt_utility=>get_wb_version( l_version )
*    ).
*
*    TRY.
*        lo_object_source_class ?= lo_result_obj_intf.
*        lo_object_source_class->access_permission( access_mode = seok_access_show ).
*      CATCH cx_oo_access_permission INTO DATA(lo_obj_err).
*        IF lo_obj_err IS BOUND.
*          RETURN.
*        ENDIF.
*      CATCH cx_sy_move_cast_error ##no_handler.
*    ENDTRY.
*
*    lo_object_source_class->get_source(
*      IMPORTING
*        source = DATA(lt_source)
*    ).
*
*    LOOP AT lt_source ASSIGNING FIELD-SYMBOL(<l_line>).
*
*      IF l_source IS INITIAL.
*        l_source = <l_line> && cl_abap_char_utilities=>newline.
*      ELSE.
*        l_source = l_source  && <l_line> && cl_abap_char_utilities=>newline.
*      ENDIF.
*
*    ENDLOOP.

  ENDMETHOD.

  METHOD search.

    DATA: l_class_name        TYPE string,
          l_short_description TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND devclass = @l_package
        AND delflag <> @abap_true
      INTO TABLE @DATA(lt_tadir).                       "#EC CI_GENBUFF

    IF sy-subrc <> 0.
      r_response = |No class found in package { l_package }.|.
      RETURN.
    ENDIF.

    l_class_name = |*{ i_class_name }*|.

    l_short_description = |*{ i_short_description }*|.

    LOOP AT lt_tadir ASSIGNING FIELD-SYMBOL(<ls_tadir>).

      IF l_class_name IS NOT INITIAL.

        IF NOT <ls_tadir>-obj_name CP l_class_name.
          CONTINUE.
        ENDIF.

      ENDIF.

      DATA(l_is_active) = me->_is_active( CONV #( <ls_tadir>-obj_name ) ).

      SELECT SINGLE clsname, langu, descript
        FROM seoclasstx
        INTO @DATA(ls_seoclasstx)
        WHERE clsname = @<ls_tadir>-obj_name
          AND langu = @sy-langu.

      IF sy-subrc <> 0.
        CLEAR ls_seoclasstx.
      ENDIF.

      IF i_short_description IS NOT INITIAL.

        IF NOT ls_seoclasstx-descript CP l_short_description.
          CONTINUE.
        ENDIF.

      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_response = |{ r_response }Class: { <ls_tadir>-obj_name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { ls_seoclasstx-descript }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Package: { <ls_tadir>-devclass }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Original language: { <ls_tadir>-masterlang }{ cl_abap_char_utilities=>newline }|.

      IF l_is_active = abap_false.
        r_response = |{ r_response }Activation status: Inactive{ cl_abap_char_utilities=>newline }|.
      ELSE.
        r_response = |{ r_response }Activation status: Active{ cl_abap_char_utilities=>newline }|.
      ENDIF.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No class found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD get_properties.

    CLEAR r_response.

    DATA(l_class_name) = i_class_name.

    l_class_name =  to_upper( condense( l_class_name ) ).

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_class_name
        AND delflag <> @abap_true
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Class { l_class_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_is_active) = me->_is_active( l_class_name ).

    SELECT SINGLE clsname, langu, descript
      FROM seoclasstx
      INTO @DATA(ls_seoclasstx)
      WHERE clsname = @ls_tadir-obj_name
        AND langu = @sy-langu.

    r_response = |{ r_response }Class: { ls_tadir-obj_name }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }Description: { ls_seoclasstx-descript }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }Package: { ls_tadir-devclass }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }Original language: { ls_tadir-masterlang }{ cl_abap_char_utilities=>newline }|.

    IF l_is_active = abap_false.
      r_response = |{ r_response }Activation status: Inactive|.
    ELSE.
      r_response = |{ r_response }Activation status: Active|.
    ENDIF.

    DATA(l_current_transport_request) = me->get_current_transport_request( l_class_name ).

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Transport Request: { l_current_transport_request }|.
    ENDIF.

  ENDMETHOD.

  METHOD update.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    DATA(l_class_name) = i_class_name.

    l_class_name =  to_upper( condense( l_class_name ) ).

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_class_name
        AND delflag <> @abap_true
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Class { l_class_name } not found.|.
      RETURN.
    ENDIF.

    me->is_supported(
      EXPORTING
        i_class_name   = l_class_name
      IMPORTING
        e_is_supported = DATA(l_is_supported)
        e_response     = r_response
    ).

    IF l_is_supported = abap_false.
      RETURN.
    ENDIF.

    me->_lock(
      EXPORTING
        i_class_name = i_class_name
      IMPORTING
        e_error      = DATA(l_lock_error)
    ).

    IF l_lock_error IS NOT INITIAL.
      r_response = |Class { l_class_name } was not updated. { l_lock_error }|.
      RETURN.
    ENDIF.

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ mc_uri }/{ l_class_name }/source/main?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'text/plain' ) ).

    ls_request-message_body = cl_abap_codepage=>convert_to( source = i_source ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    r_response = me->_get_error( ls_response ).

    IF r_response IS NOT INITIAL.

      me->_unlock( i_class_name ).

      RETURN.

    ENDIF.

    IF i_short_description IS NOT INITIAL.

      me->_get_properties(
        EXPORTING
          i_class_name = i_class_name
        IMPORTING
          e_s_abap_class  = DATA(ls_abap_class)
      ).

      ls_abap_class-description = i_short_description.

      me->_set_properties(
        EXPORTING
          i_class_name = i_class_name
          i_transport_request = i_transport_request
          i_s_abap_class       = ls_abap_class
        IMPORTING
          e_error_description = DATA(l_error_description)
          e_success           = DATA(l_properties_updated)
      ).

      IF l_properties_updated = abap_false.

        r_response = |Class { i_class_name } source code updated but the description was not.|.

        IF l_error_description IS NOT INITIAL.
          r_response = |{ r_response }Error: { l_error_description }|.
        ENDIF.

        me->_unlock( i_class_name ).

        RETURN.

      ENDIF.

    ENDIF.

    me->_unlock( i_class_name ).

    r_response = |Class { i_class_name } updated successfully!|.

  ENDMETHOD.

  METHOD check_syntax.

    DATA lt_checkrun_objects TYPE seu_adt_check_run_objects.

    DATA ls_request  TYPE sadt_rest_request.
    DATA ls_response TYPE sadt_rest_response.

    FREE r_response.

    FREE me->_t_check_run_reports.

    ls_request-request_line-method = 'POST'.
    ls_request-request_line-uri = '/sap/bc/adt/checkruns?reporters=abapCheckRun'.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )
                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.checkobjects+xml' )   ).

    DATA(l_class_name) = i_class_name.

    l_class_name = to_lower( condense( l_class_name ) ).

    DATA(l_tadir_name) = to_upper( l_class_name ).

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_tadir_name
        AND delflag <> @abap_true
      INTO @DATA(l_exists).

    IF sy-subrc <> 0.
      r_response = |Class { l_tadir_name } not found.|.
      RETURN.
    ENDIF.

    lt_checkrun_objects = VALUE #( ( object_reference-uri = |{ mc_uri }/{ cl_http_utility=>escape_url( CONV string( l_class_name ) ) }|
                                     version = 'inactive' ) ).

    TRY.

        CALL TRANSFORMATION sadt_check_run_objects
          SOURCE
            checkrunobjects = lt_checkrun_objects
          RESULT XML
            ls_request-message_body.

      CATCH cx_transformation_error.
        RETURN.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    IF condense( ls_response-status_line-status_code ) <> '200'.
      r_response = |The syntax check of class { l_tadir_name } could not be executed: { ls_response-status_line-status_code } { ls_response-status_line-reason_phrase }|.
      RETURN.
    ENDIF.

    DATA(l_message_body) = cl_abap_codepage=>convert_from( source = ls_response-message_body ).

    me->_deserialize_check_run_reports(
      EXPORTING
        i_xml                = ls_response-message_body
      IMPORTING
        et_check_run_reports = me->_t_check_run_reports
    ).

    IF me->_t_check_run_reports IS INITIAL.
      r_response = |The syntax check of class { l_tadir_name } returned no report. The result is unknown.|.
      RETURN.
    ENDIF.

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_report>)
      WHERE status <> if_adt_check_run_response=>c_s_check_run_status-processed.
      r_response = |The syntax check of class { l_tadir_name } was not processed: { <ls_report>-status_text }|.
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
      r_response = |The class { i_class_name } has no syntax errors.|.
    ENDIF.

  ENDMETHOD.

  METHOD get_current_transport_request.

    DATA(l_class_name) = i_class_name.

    l_class_name = to_upper( condense( l_class_name ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_class_name
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    r_response = l_transport_request.

  ENDMETHOD.

  METHOD is_supported.

    CLEAR e_response.

    e_is_supported = abap_false.

    DATA(l_class_name) = i_class_name.

    l_class_name = to_upper( condense( l_class_name ) ).

    SELECT SINGLE genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_class_name
        AND delflag = @space
      INTO @DATA(l_genflag).

    IF l_genflag IS NOT INITIAL.
      e_response = |Class { l_class_name } was not changed. Generated classes are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    SELECT clsname, version, category
      FROM seoclassdf
      WHERE clsname = @l_class_name
      ORDER BY version
      INTO TABLE @DATA(lt_seoclassdf).

    LOOP AT lt_seoclassdf ASSIGNING FIELD-SYMBOL(<ls_seoclassdf>).

      IF <ls_seoclassdf>-category <> seoc_category_general
        AND <ls_seoclassdf>-category <> seoc_category_exception
        AND <ls_seoclassdf>-category <> seoc_category_test_class.

        e_response = |Class { l_class_name } was not changed. Classes of category { <ls_seoclassdf>-category } are not supported. Update must be done manually by the ABAP developer.|.

        RETURN.

      ENDIF.

    ENDLOOP.

    e_is_supported = abap_true.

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

  METHOD activate.

    DATA: lt_objects   TYPE STANDARD TABLE OF dwinactiv,
          ls_object    TYPE dwinactiv,
          lv_no_force  TYPE boole_d,
          lo_checklist TYPE REF TO cl_wb_checklist.

    DATA(l_class_name) = i_class_name.

    l_class_name = to_upper( condense( l_class_name ) ).

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_class_name
        AND delflag <> @abap_true
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Class { l_class_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_has_errors) = abap_false.

    r_response = me->check_syntax( i_class_name = i_class_name ).

    LOOP AT me->_t_check_run_reports ASSIGNING FIELD-SYMBOL(<ls_check_run_report>).
      LOOP AT <ls_check_run_report>-results ASSIGNING FIELD-SYMBOL(<ls_result>).
        IF <ls_result>-type = 'E'.
          l_has_errors = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    IF l_has_errors = abap_true.
      DATA(l_response) = |Error(s) found while activating the class { i_class_name }.{ cl_abap_char_utilities=>newline }|.
      r_response = l_response && r_response.
      RETURN.
    ENDIF.

    ls_object-object   = me->mc_object.
    ls_object-obj_name = l_class_name.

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
      " Handle activation error
      r_response = |Error while activating the class { i_class_name }.|.
      RETURN.
    ENDIF.

    FREE r_response.

    lo_checklist->get_error_messages(
      IMPORTING
        p_error_tab = DATA(lt_errors)                 " Error Message Table
    ).

    LOOP AT lt_errors ASSIGNING FIELD-SYMBOL(<ls_error>).

      IF sy-tabix = 1.
        r_response = |Error(s) while activating the class { i_class_name }.{ cl_abap_char_utilities=>newline }|.
      ENDIF.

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

    IF me->_is_active( l_class_name ) = abap_true.

      r_response = |Class { i_class_name } activated.|.

    ELSEIF r_response IS INITIAL.

      r_response = |Class { i_class_name } was not activated.|.

    ENDIF.

  ENDMETHOD.

  METHOD _get_source_code.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    DATA(l_class_name) = to_lower( condense( i_class_name ) ).

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }/source/main|.

    IF i_include IS NOT INITIAL.
      ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }/includes/{ i_include }|.
    ENDIF.

    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'text/plain' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    r_source = me->_get_error( ls_response ).

    IF r_source IS NOT INITIAL.
      RETURN.
    ENDIF.

    r_source = cl_abap_codepage=>convert_from( source = ls_response-message_body ).

  ENDMETHOD.

  METHOD _lock.

    DATA: ls_request     TYPE sadt_rest_request,
          ls_response    TYPE sadt_rest_response,
          ls_lock_result TYPE sadt_object_lock_result2,
          ls_exc_data    TYPE sadt_exception.

    DATA l_langu TYPE t002-laiso.

    CLEAR: e_error, me->_lock_handle.

    DATA(l_class_name) = to_lower( condense( i_class_name ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }?_action=LOCK&accessMode=MODIFY|.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.as+xml;charset=UTF-8;dataname=com.sap.adt.lock.result2;q=0.9' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    TRY.

        CALL TRANSFORMATION sadt_id
          SOURCE XML ls_response-message_body
          RESULT data = ls_lock_result.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    IF ls_lock_result-lock_handle IS NOT INITIAL.

      me->_lock_handle = ls_lock_result-lock_handle.

      IF ls_lock_result-modification_support = if_adt_lock_result=>co_mod_support_logged_only.

        me->_unlock( i_class_name ).

        CLEAR me->_lock_handle.

        e_error = |Changing it would be a modification without the Modification Assistant.|.

      ENDIF.

      RETURN.

    ENDIF.

    TRY.

        SELECT SINGLE laiso FROM t002 INTO @l_langu WHERE spras = @sy-langu.

        CALL TRANSFORMATION sadt_exception
          SOURCE XML ls_response-message_body
          RESULT exception_data = ls_exc_data
                 langu          = l_langu.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    IF ls_exc_data-message IS NOT INITIAL.
      e_error = ls_exc_data-message.
    ELSE.
      e_error = |The class could not be locked.|.
    ENDIF.

  ENDMETHOD.

  METHOD _unlock.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    DATA(l_class_name) = to_lower( condense( i_class_name ) ).

    ls_request-request_line-method = 'POST' ##NO_TEXT.
    ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }?_action=UNLOCK&lockHandle={ me->_lock_handle }| ##NO_TEXT.
    ls_request-request_line-version = 'HTTP/1.1' ##NO_TEXT.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

  ENDMETHOD.

  METHOD _get_line_and_column_from_uri.

    DATA: l_line   TYPE string,
          l_column TYPE string.

    e_line = 0.
    e_column = 0.

    SPLIT i_uri AT '#start=' INTO TABLE DATA(lt_parts).

    IF lines( lt_parts ) = 2.

      SPLIT lt_parts[ 2 ] AT ',' INTO l_line l_column.

      l_line = condense( l_line ).

      l_column = condense( l_column ).

      IF l_line CO '0123456789'.
        e_line = l_line.
      ENDIF.

      IF l_column CO '0123456789'.
        e_column = l_column.
      ENDIF.

    ENDIF.

  ENDMETHOD.

  METHOD _get_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response,
          ls_exc_data TYPE sadt_exception.

    DATA l_langu TYPE t002-laiso.

    CLEAR: e_s_abap_class, e_error_message.

    DATA(l_class_name) = to_lower( condense( i_class_name ) ).

    ls_request-request_line-method = 'GET'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.oo.classes.v4+xml, application/vnd.sap.adt.oo.classes.v3+xml, application/vnd.sap.adt.oo.classes.v2+xml, application/vnd.sap.adt.oo.classes+xml' ) ).

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    IF ls_response-message_body IS INITIAL.
      RETURN.
    ENDIF.

    TRY.

        CALL TRANSFORMATION class_transformation
          SOURCE XML ls_response-message_body
          RESULT abap_class = e_s_abap_class.

        RETURN.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    IF ls_response-message_body IS NOT INITIAL.

      TRY.

          SELECT SINGLE laiso FROM t002 INTO @l_langu WHERE spras = @sy-langu.

          CALL TRANSFORMATION sadt_exception
            SOURCE XML ls_response-message_body
            RESULT exception_data = ls_exc_data
                   langu          = l_langu.

        CATCH cx_transformation_error ##NO_HANDLER.
      ENDTRY.

    ENDIF.

    IF ls_exc_data-message IS NOT INITIAL.
      e_error_message = ls_exc_data-message.
    ENDIF.

  ENDMETHOD.

  METHOD _set_properties.

    DATA: ls_request  TYPE sadt_rest_request,
          ls_response TYPE sadt_rest_response.

    CLEAR: e_error_description,
           e_success.

    DATA(l_class_name) = to_lower( condense( i_class_name ) ).
    DATA(l_transport_request) = to_upper( condense( i_transport_request ) ).

    ls_request-request_line-method = 'PUT'.
    ls_request-request_line-uri = |{ me->mc_uri }/{ l_class_name }?lockHandle={ me->_lock_handle }&corrNr={ l_transport_request }|.
    ls_request-request_line-version = 'HTTP/1.1'.

    ls_request-header_fields = VALUE #( ( name = 'Accept'
                                          value = 'application/vnd.sap.adt.checkmessages+xml' )

                                        ( name = 'Content-Type'
                                          value = 'application/vnd.sap.adt.oo.classes.v2+xml' ) ).

    TRY.

        CALL TRANSFORMATION class_transformation
          SOURCE abap_class = i_s_abap_class
          RESULT XML ls_request-message_body.

      CATCH cx_transformation_error ##NO_HANDLER.
    ENDTRY.

    CALL FUNCTION 'SADT_REST_RFC_ENDPOINT'
      EXPORTING
        request  = ls_request
      IMPORTING
        response = ls_response.

    e_error_description = me->_get_error( ls_response ).

    e_success = xsdbool( e_error_description IS INITIAL ).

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

  METHOD _is_active.

    DATA: lt_messages TYPE STANDARD TABLE OF sprot_u WITH DEFAULT KEY,
          lt_e071     TYPE STANDARD TABLE OF e071 WITH DEFAULT KEY.

    DATA ls_e071 TYPE e071.

    ls_e071-object   = mc_object.
    ls_e071-obj_name = to_upper( condense( i_class_name ) ).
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
