CLASS ycl_aai_fc_cds_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'DDLS'.

    METHODS create
      IMPORTING
                i_name              TYPE yde_aai_fc_cds_view
                i_short_description TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
                i_source            TYPE string
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_name            TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_response) TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_name              TYPE yde_aai_fc_cds_view OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update
      IMPORTING
                i_name              TYPE yde_aai_fc_cds_view
                i_short_description TYPE as4text OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_source            TYPE string
      RETURNING VALUE(r_response)   TYPE string.

    METHODS delete
      IMPORTING
                i_name              TYPE yde_aai_fc_cds_view
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS check
      IMPORTING
                i_name            TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_response) TYPE string.

    METHODS activate
      IMPORTING
                i_name            TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_response) TYPE string.

    METHODS get_current_transport_request
      IMPORTING
                i_name            TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    "Checks the DDL source (not the CDS entity), because a CDS view that was never activated has no entity yet
    METHODS _exists
      IMPORTING
                i_name          TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_exists) TYPE abap_bool.

    METHODS _get_package
      IMPORTING
                i_name           TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_package) TYPE devclass.

    METHODS _has_inactive_version
      IMPORTING
                i_name            TYPE ddlname
      RETURNING VALUE(r_inactive) TYPE abap_bool.

    "Errors of the DDL source check (inactive version if there is one), one per line with line and column
    METHODS _get_check_errors
      IMPORTING
                i_name          TYPE yde_aai_fc_cds_view
      RETURNING VALUE(r_errors) TYPE string.

    "Registers the inactive version in the inactive objects list (DWINACTIV), so that ADT shows it.
    "The DDL handler saves the inactive version without registering it. The activation removes the entry.
    METHODS _add_to_inactive_list
      IMPORTING
        i_name TYPE ddlname.

    "Text for a failed activation: exception text and the errors of the DDL source check
    METHODS _get_activation_errors
      IMPORTING
                i_name            TYPE ddlname
                i_error           TYPE string
      RETURNING VALUE(r_response) TYPE string.


ENDCLASS.



CLASS ycl_aai_fc_cds_tools IMPLEMENTATION.


  METHOD activate.

    DATA l_name TYPE ddlname.

    CLEAR r_response.

    l_name = condense( to_upper( i_name ) ).

    IF me->_exists( l_name ) = abap_false.
      r_response = |CDS view { l_name } not found.|.
      RETURN.
    ENDIF.

    IF me->_has_inactive_version( l_name ) = abap_false.
      r_response = |CDS view { l_name } has no inactive version. It is already active.|.
      RETURN.
    ENDIF.

    DATA(lo_ddl_handler) = cl_dd_ddl_handler_factory=>create( ).

    TRY.

        lo_ddl_handler->activate(
          EXPORTING
            name = l_name
        ).

      CATCH cx_dd_ddl_activate INTO DATA(lo_ex).

        DATA(l_error) = lo_ex->get_text( ).

    ENDTRY.

    COMMIT WORK.

    "The activation is successful only if the inactive version is gone
    IF me->_has_inactive_version( l_name ) = abap_false.

      r_response = |CDS view { l_name } activated successfully.|.

      IF l_error IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Warning: { l_error }|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |CDS view { l_name } was not activated.{ me->_get_activation_errors( i_name  = l_name
                                                                                      i_error = l_error ) }|.

  ENDMETHOD.


  METHOD check.

    r_response = me->_get_check_errors( i_name ).

    IF r_response IS INITIAL.
      r_response = |No errors found in the CDS view { i_name }|.
    ENDIF.

  ENDMETHOD.


  METHOD create.

    DATA ls_ddddlsrcv_wa TYPE ddddlsrcv.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    ls_ddddlsrcv_wa-ddtext = i_short_description.
    ls_ddddlsrcv_wa-ddlname = condense( to_upper( i_name ) ).
    ls_ddddlsrcv_wa-source = i_source.
    ls_ddddlsrcv_wa-ddlanguage = sy-langu.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    DATA(lo_ddl_handler) = cl_dd_ddl_handler_factory=>create( ).

    TRY.

        lo_ddl_handler->save(
          EXPORTING
            name             = ls_ddddlsrcv_wa-ddlname
            put_state        = 'N'
            ddddlsrcv_wa     = ls_ddddlsrcv_wa
        ).

        lo_ddl_handler->write_tadir(
          EXPORTING
            objectname = ls_ddddlsrcv_wa-ddlname
            devclass   = l_package
            prid       = 0
        ).

      CATCH cx_dd_ddl_save INTO DATA(lo_ex_save).

        r_response = |Error: { lo_ex_save->get_text( ) }|.

        RETURN.

    ENDTRY.

    me->_add_to_inactive_list( ls_ddddlsrcv_wa-ddlname ).

    TRY.

        lo_ddl_handler->activate(
          EXPORTING
            name = ls_ddddlsrcv_wa-ddlname
        ).

      CATCH cx_dd_ddl_activate INTO DATA(lo_ex_activate).

        DATA(l_activation_error) = lo_ex_activate->get_text( ).

    ENDTRY.

    "The CDS view exists also if the activation failed, so it is added to the transport request in any case
    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = ls_ddddlsrcv_wa-ddlname )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF me->_has_inactive_version( ls_ddddlsrcv_wa-ddlname ) = abap_false.
      r_response = |CDS view { ls_ddddlsrcv_wa-ddlname } created successfully.|.
    ELSE.
      r_response = |CDS view { ls_ddddlsrcv_wa-ddlname } created but not activated.{ me->_get_activation_errors( i_name  = ls_ddddlsrcv_wa-ddlname
                                                                                                                 i_error = l_activation_error ) }|.
    ENDIF.

    IF l_inserted = abap_false.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }An error occurred and it was not added to the transport request { l_transport_request }.|.
    ENDIF.

  ENDMETHOD.

  METHOD read.

    DATA l_name TYPE ddlname.

    FREE r_response.

    l_name = condense( to_upper( i_name ) ).

    IF me->_exists( l_name ) = abap_false.

      r_response = |CDS view { i_name } not found.|.

      RETURN.

    ENDIF.

    DATA(lo_ddl_handler) = cl_dd_ddl_handler_factory=>create( ).

    TRY.

        "State M: the inactive version if there is one, otherwise the active version
        lo_ddl_handler->read(
          EXPORTING
            name         = l_name
            get_state    = 'M'
          IMPORTING
            ddddlsrcv_wa = DATA(ls_ddlsrcv_wa)
        ).

        IF ls_ddlsrcv_wa IS NOT INITIAL.
          r_response = ls_ddlsrcv_wa-source.
        ELSE.

          r_response = |CDS view { i_name } not found.|.

        ENDIF.

      CATCH cx_dd_ddl_read INTO DATA(lo_ex).

        r_response = lo_ex->get_text( ).

    ENDTRY.

  ENDMETHOD.

  METHOD search.

    DATA: l_name              TYPE ddlname,
          l_short_description TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND devclass = @l_package
      INTO TABLE @DATA(lt_tadir). "#EC CI_GENBUFF

    IF sy-subrc <> 0.
      r_response = |No CDS views found in package { l_package }.|.
      RETURN.
    ENDIF.

    l_name = |*{ i_name }*|.

    l_short_description = |*{ i_short_description }*|.

    LOOP AT lt_tadir ASSIGNING FIELD-SYMBOL(<ls_tadir>).

      IF i_name IS NOT INITIAL.

        IF NOT <ls_tadir>-obj_name CP l_name.
          CONTINUE.
        ENDIF.

      ENDIF.

      SELECT ddlname, ddlanguage, ddtext
        FROM ddddlsrct
        WHERE ddlname = @<ls_tadir>-obj_name
          AND ddlanguage = @<ls_tadir>-masterlang
        INTO @DATA(ls_ddddlsrct)
        UP TO 1 ROWS.
      ENDSELECT.

      IF i_short_description IS NOT INITIAL.

        IF NOT ls_ddddlsrct-ddtext CP l_short_description.
          CONTINUE.
        ENDIF.

      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_response = |{ r_response }CDS view: { <ls_tadir>-obj_name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { ls_ddddlsrct-ddtext }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No CDS views found.|.
    ENDIF.

  ENDMETHOD.

  METHOD update.

    DATA ls_ddddlsrcv_wa TYPE ddddlsrcv.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    ls_ddddlsrcv_wa-ddtext = i_short_description.
    ls_ddddlsrcv_wa-ddlname = condense( to_upper( i_name ) ).
    ls_ddddlsrcv_wa-source = i_source.
    ls_ddddlsrcv_wa-ddlanguage = sy-langu.

    IF me->_exists( ls_ddddlsrcv_wa-ddlname ) = abap_false.

      r_response = |CDS view { i_name } not found.|.

      RETURN.

    ENDIF.

    DATA(l_package) = me->_get_package( i_name = ls_ddddlsrcv_wa-ddlname ).

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = ls_ddddlsrcv_wa-ddlname )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |An error occurred and it was not possible to use the transport request { l_transport_request } to record the change.|.
      RETURN.
    ENDIF.

    DATA(lo_ddl_handler) = cl_dd_ddl_handler_factory=>create( ).

    TRY.

        lo_ddl_handler->save(
          EXPORTING
            name             = ls_ddddlsrcv_wa-ddlname
            put_state        = 'N'
            ddddlsrcv_wa     = ls_ddddlsrcv_wa
        ).

      CATCH cx_dd_ddl_save INTO DATA(lo_ex_save).

        r_response = |Error: { lo_ex_save->get_text( ) }|.

        RETURN.

    ENDTRY.

    me->_add_to_inactive_list( ls_ddddlsrcv_wa-ddlname ).

    TRY.

        lo_ddl_handler->activate(
          EXPORTING
            name = ls_ddddlsrcv_wa-ddlname
        ).

      CATCH cx_dd_ddl_activate INTO DATA(lo_ex_activate).

        DATA(l_activation_error) = lo_ex_activate->get_text( ).

    ENDTRY.

    IF me->_has_inactive_version( ls_ddddlsrcv_wa-ddlname ) = abap_false.
      r_response = |CDS view { ls_ddddlsrcv_wa-ddlname } updated successfully.|.
    ELSE.
      r_response = |CDS view { ls_ddddlsrcv_wa-ddlname } updated but not activated.{ me->_get_activation_errors( i_name  = ls_ddddlsrcv_wa-ddlname
                                                                                                                 i_error = l_activation_error ) }|.
    ENDIF.

  ENDMETHOD.

  METHOD delete.

    DATA l_name TYPE ddlname.

    FREE r_response.

    l_name = condense( to_upper( i_name ) ).

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    IF me->_exists( l_name ) = abap_false.
      r_response = |CDS view { i_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_package) = me->_get_package( i_name = l_name ).

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_name )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |An error occurred and it was not possible to use the transport request { l_transport_request } to record the change.|.
      RETURN.
    ENDIF.

    DATA(lo_ddl_handler) = cl_dd_ddl_handler_factory=>create( ).

    TRY.

        lo_ddl_handler->delete(
          EXPORTING
            name = l_name
        ).

      CATCH cx_dd_ddl_delete INTO DATA(lo_ex).

        r_response = lo_ex->get_text( ).

        RETURN.

    ENDTRY.

    r_response = |CDS view { l_name } deleted successfully.|.

  ENDMETHOD.

  METHOD get_current_transport_request.

    DATA(l_cds_view_name) = i_name.

    l_cds_view_name = condense( to_upper( l_cds_view_name ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_cds_view_name
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    r_response = l_transport_request.

  ENDMETHOD.

  METHOD _exists.

    SELECT SINGLE @abap_true
      FROM ddddlsrc
      INTO @r_exists
      WHERE ddlname = @i_name.

  ENDMETHOD.

  METHOD _get_package.

    SELECT SINGLE devclass
      FROM tadir
      WHERE pgmid = @me->mc_pgmid
        AND object = @me->mc_object
        AND obj_name = @i_name
       INTO @r_package.

  ENDMETHOD.

  METHOD _has_inactive_version.

    SELECT SINGLE @abap_true
      FROM ddddlsrc
      WHERE ddlname  = @i_name
        AND as4local = 'N'
      INTO @r_inactive.

  ENDMETHOD.

  METHOD _add_to_inactive_list.

    CALL FUNCTION 'RS_INSERT_INTO_WORKING_AREA'
      EXPORTING
        object            = mc_object
        obj_name          = CONV trobj_name( i_name )
      EXCEPTIONS
        wrong_object_name = 1
        OTHERS            = 2.

    IF sy-subrc <> 0.
      "Not critical: the inactive version exists anyway, only ADT does not show it
      RETURN.
    ENDIF.

  ENDMETHOD.

  METHOD _get_activation_errors.

    CLEAR r_response.

    IF i_error IS NOT INITIAL.
      r_response = |{ cl_abap_char_utilities=>newline }Error: { i_error }|.
    ENDIF.

    "The activation log of DDL sources has no reasons, so the reasons come from the check of the inactive version
    DATA(l_check_errors) = me->_get_check_errors( i_name ).

    IF l_check_errors IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_check_errors }|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_check_errors.

    DATA lt_error_list TYPE if_ddic_wb_ddls_svc=>ty_error_wb_tab.

    DATA l_objkey  TYPE seu_objkey.
    DATA l_version TYPE as4local.

    DATA lo_object_data TYPE REF TO cl_ddic_wb_ddls_object_data.

    CLEAR r_errors.

    DATA(lo_ddls_svc) = cl_ddic_wb_ddls_svc=>get_ddls_svc_instance( ).

    l_objkey = to_upper( condense( i_name ) ).

    l_version = 'N'.

    lo_object_data = NEW #( ).

    TRY.

        lo_ddls_svc->read_ddls(
          EXPORTING
            ddls_object_key = l_objkey
            object_data     = lo_object_data
          CHANGING
            version         = l_version
        ).

        lo_ddls_svc->check(
          EXPORTING
            object_data = lo_object_data
          IMPORTING
            error_list  = lt_error_list
        ).

      CATCH cx_swb_object_does_not_exist. " The requested object does not exist

        r_errors = |Error: CDS view { l_objkey } not found.|.

        RETURN.

      CATCH cx_swb_exception INTO DATA(lo_ex). " ABAP Workbench: Exception

        r_errors = |Error: { lo_ex->get_text( ) }|.

        RETURN.

    ENDTRY.

    LOOP AT lt_error_list ASSIGNING FIELD-SYMBOL(<ls_error>)
      WHERE msgty = 'E' OR msgty = 'A'.

      MESSAGE ID <ls_error>-msgid
              TYPE 'I'
              NUMBER <ls_error>-msgno
              WITH <ls_error>-msgv1
                   <ls_error>-msgv2
                   <ls_error>-msgv3
                   <ls_error>-msgv4 INTO DATA(l_message_text).

      IF r_errors IS NOT INITIAL.
        r_errors = |{ r_errors }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_errors = |{ r_errors }Error: line { <ls_error>-line }, column { <ls_error>-column }, { l_message_text }|.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
