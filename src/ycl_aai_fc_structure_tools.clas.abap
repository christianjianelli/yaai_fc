CLASS ycl_aai_fc_structure_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    TYPES ty_dd03p_tt TYPE STANDARD TABLE OF dd03p WITH DEFAULT KEY.

    CONSTANTS: mc_pgmid    TYPE e071-pgmid  VALUE 'R3TR',
               mc_object   TYPE e071-object VALUE 'TABL',
               mc_tabclass TYPE tabclass    VALUE 'INTTAB'.

    METHODS create
      IMPORTING
                i_structure_name    TYPE yde_aai_fc_structure
                i_short_description TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
                i_t_components      TYPE ytt_aai_fc_struct_fields
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_structure_name  TYPE yde_aai_fc_structure
      RETURNING VALUE(r_response) TYPE string.

    METHODS update
      IMPORTING
                i_structure_name    TYPE yde_aai_fc_structure
                i_short_description TYPE as4text OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_t_components      TYPE ytt_aai_fc_struct_fields_upd OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS delete
      IMPORTING
                i_structure_name    TYPE yde_aai_fc_structure
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_structure_name    TYPE yde_aai_fc_structure OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS activate
      IMPORTING
                i_structure_name  TYPE yde_aai_fc_structure
      RETURNING VALUE(r_response) TYPE string.

    METHODS exists
      IMPORTING
                i_structure_name TYPE yde_aai_fc_structure
      RETURNING VALUE(r_exists)  TYPE abap_bool.

    METHODS is_locked
      IMPORTING
                i_structure_name TYPE yde_aai_fc_structure
      RETURNING VALUE(r_locked)  TYPE abap_bool.

    METHODS is_active
      IMPORTING
                i_structure_name TYPE yde_aai_fc_structure
      RETURNING VALUE(r_active)  TYPE abap_bool.

    METHODS get_current_transport_request
      IMPORTING
                i_structure_name  TYPE yde_aai_fc_structure
      RETURNING VALUE(r_response) TYPE string.

    METHODS is_supported
      IMPORTING
        i_structure_name     TYPE yde_aai_fc_structure
        i_t_structure_fields TYPE ty_dd03p_tt
      EXPORTING
        e_is_supported       TYPE abap_bool
        e_response           TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ycl_aai_fc_structure_tools IMPLEMENTATION.


  METHOD activate.

    DATA l_rc TYPE sy-subrc.

    CLEAR r_response.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    IF me->exists( l_structure_name ) = abap_false.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'DDIF_TABL_ACTIVATE'
      EXPORTING
        name        = l_structure_name
      IMPORTING
        rc          = l_rc
      EXCEPTIONS
        not_found   = 1
        put_failure = 2
        OTHERS      = 3.

    IF sy-subrc <> 0.
      l_rc = 12.
    ENDIF.

    COMMIT WORK.

    "0 - active, 4 - active with warnings, 8 and 12 - not active
    IF l_rc <= 4.
      r_response = |Structure { l_structure_name } activated successfully.|.
    ELSE.
      r_response = |Structure { l_structure_name } was not activated.|.
    ENDIF.

    IF l_rc = 0.
      RETURN.
    ENDIF.

    DATA(l_messages) = NEW ycl_aai_fc_ddic_tools_util( )->get_activation_log( i_object      = mc_object
                                                                              i_object_name = l_structure_name ).

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.


  METHOD create.

    DATA lt_structure_fields TYPE STANDARD TABLE OF dd03p.

    DATA ls_structure TYPE dd02v.

    DATA l_rc TYPE i.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    IF l_structure_name IS INITIAL.
      r_response = |The structure name is mandatory.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_structure_name
        AND delflag = @space
      INTO @DATA(l_exists).

    IF sy-subrc = 0.
      r_response = |The structure { l_structure_name } already exists.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.

      r_response = |The transport request { l_transport_request } is invalid.|.

      RETURN.

    ENDIF.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    DATA(lo_aai_fc_ddic_tools) = NEW ycl_aai_fc_ddic_tools_util( ).

    ls_structure-tabname = l_structure_name.
    ls_structure-tabclass = mc_tabclass.
    ls_structure-ddtext = i_short_description.
    ls_structure-ddlanguage = sy-langu.

    LOOP AT i_t_components ASSIGNING FIELD-SYMBOL(<ls_component>).

      DATA(l_position) = sy-tabix.

      APPEND INITIAL LINE TO lt_structure_fields ASSIGNING FIELD-SYMBOL(<ls_structure_field>).

      <ls_structure_field>-tabname = l_structure_name.
      <ls_structure_field>-fieldname = condense( to_upper( <ls_component>-field_name ) ).
      <ls_structure_field>-position = l_position.
      <ls_structure_field>-ddlanguage = sy-langu.
      <ls_structure_field>-ddtext = <ls_component>-short_description.
      <ls_structure_field>-rollname = <ls_component>-data_element.

      IF <ls_component>-data_type IS NOT INITIAL.

        lo_aai_fc_ddic_tools->determine_data_type(
          EXPORTING
            i_data_type = <ls_component>-data_type
          IMPORTING
            e_data_type = DATA(l_data_type)
            e_error     = DATA(l_error)
        ).

        IF l_error IS INITIAL.
          <ls_structure_field>-datatype = l_data_type.
        ELSE.
          r_response = l_error.
          RETURN.
        ENDIF.

      ENDIF.

      <ls_structure_field>-leng = <ls_component>-length.
      <ls_structure_field>-decimals = <ls_component>-decimals.

      IF <ls_component>-ref_field IS NOT INITIAL.
        <ls_structure_field>-reftable = l_structure_name.
        <ls_structure_field>-reffield = condense( to_upper( <ls_component>-ref_field ) ).
      ENDIF.

    ENDLOOP.

    CALL FUNCTION 'DDIF_TABL_PUT'
      EXPORTING
        name              = ls_structure-tabname
        dd02v_wa          = ls_structure
      TABLES
        dd03p_tab         = lt_structure_fields
      EXCEPTIONS
        tabl_not_found    = 1
        name_inconsistent = 2
        tabl_inconsistent = 3
        put_failure       = 4
        put_refused       = 5
        OTHERS            = 6.

    IF sy-subrc <> 0.
      r_response = |An error occurred while creating the structure { l_structure_name }.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'TR_TADIR_INTERFACE'
      EXPORTING
        wi_test_modus                  = ' '
        wi_tadir_pgmid                 = mc_pgmid
        wi_tadir_object                = mc_object
        wi_tadir_obj_name              = CONV sobj_name( l_structure_name )
        wi_tadir_author                = sy-uname
        wi_tadir_devclass              = l_package
        wi_set_genflag                 = abap_false
      EXCEPTIONS
        tadir_entry_not_existing       = 1
        tadir_entry_ill_type           = 2
        no_systemname                  = 3
        no_systemtype                  = 4
        original_system_conflict       = 5
        object_reserved_for_devclass   = 6
        object_exists_global           = 7
        object_exists_local            = 8
        object_is_distributed          = 9
        obj_specification_not_unique   = 10
        no_authorization_to_delete     = 11
        devclass_not_existing          = 12
        simultanious_set_remove_repair = 13
        order_missing                  = 14
        no_modification_of_head_syst   = 15
        pgmid_object_not_allowed       = 16
        masterlanguage_not_specified   = 17
        devclass_not_specified         = 18
        specify_owner_unique           = 19
        loc_priv_objs_no_repair        = 20
        gtadir_not_reached             = 21
        object_locked_for_order        = 22
        change_of_class_not_allowed    = 23
        no_change_from_sap_to_tmp      = 24
        OTHERS                         = 25.

    IF sy-subrc <> 0.
      r_response = |An error occurred while creating the TADIR entry for the newly created structure { l_structure_name }.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'DDIF_TABL_ACTIVATE'
      EXPORTING
        name        = ls_structure-tabname
      IMPORTING
        rc          = l_rc
      EXCEPTIONS
        not_found   = 1
        put_failure = 2
        OTHERS      = 3.

    IF sy-subrc <> 0 OR l_rc > 4.
      r_response = |An error occurred while activating the structure { l_structure_name }.{ cl_abap_char_utilities=>newline }|.

      DATA(l_messages) = NEW ycl_aai_fc_ddic_tools_util( )->get_activation_log( i_object      = mc_object
                                                                                i_object_name = l_structure_name ).

      IF l_messages IS NOT INITIAL.
        r_response = |{ r_response }{ l_messages }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      DATA(l_inactive) = abap_true.
    ENDIF.

    COMMIT WORK.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_structure_name )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |{ r_response }Structure { l_structure_name } created but it was not possible to add it to the transport request { l_transport_request }.|.
      RETURN.
    ENDIF.

    IF l_inactive = abap_false.
      r_response = |Structure { l_structure_name } created successfully.|.
    ELSE.
      r_response = |{ r_response }Structure { l_structure_name } created but not activated.|.
    ENDIF.

  ENDMETHOD.


  METHOD delete.

    DATA lt_objects_with_references TYPE STANDARD TABLE OF dcobjbez.

    DATA l_deleted TYPE abap_bool.

    CLEAR r_response.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    IF me->exists( l_structure_name ) = abap_false.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.

      r_response = |The transport request { l_transport_request } is invalid.|.

      RETURN.

    ENDIF.

    SELECT SINGLE pgmid, object, obj_name, masterlang, devclass
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_structure_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    CALL FUNCTION 'DDIF_OBJECT_DELETE'
      EXPORTING
        type                    = mc_object
        name                    = l_structure_name
      IMPORTING
        deleted                 = l_deleted
      TABLES
        objects_with_references = lt_objects_with_references
      EXCEPTIONS
        illegal_input           = 1
        no_authority            = 2
        OTHERS                  = 3.

    IF sy-subrc <> 0 OR l_deleted IS INITIAL.

      r_response = |Structure { l_structure_name } was not deleted.|.

      LOOP AT lt_objects_with_references ASSIGNING FIELD-SYMBOL(<ls_objects_with_references>).

        IF sy-tabix = 1.
          r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The Structure { l_structure_name } is still being referenced by the following object(s):|.
        ENDIF.

        r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Object Name: { <ls_objects_with_references>-name } Type: { <ls_objects_with_references>-type } |.

      ENDLOOP.

      RETURN.

    ENDIF.

    IF ls_tadir IS NOT INITIAL.

      lo_cts_api->insert_object(
        EXPORTING
          i_s_object = VALUE #( trkorr = l_transport_request
                                object = mc_object
                                obj_name = l_structure_name )
          i_object_class = 'DICT'
          i_package = ls_tadir-devclass
          i_language = sy-langu
        IMPORTING
          e_inserted = DATA(l_inserted)
      ).

    ENDIF.

    IF l_inserted = abap_false.
      r_response = |{ r_response }Structure { l_structure_name } deleted but it was not possible to add it to the transport request { l_transport_request }.|.
    ENDIF.

    IF r_response IS INITIAL.
      r_response = |Structure { l_structure_name } was deleted successfully.|.
    ELSE.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Structure { l_structure_name } was deleted.|.
    ENDIF.

  ENDMETHOD.


  METHOD exists.

    SELECT SINGLE @abap_true
      FROM dd02l
      INTO @r_exists
      WHERE tabname = @i_structure_name
        AND tabclass = @mc_tabclass.

  ENDMETHOD.


  METHOD get_current_transport_request.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_structure_name
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    r_response = l_transport_request.

  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.

    DATA l_response TYPE string.

    DATA(l_create) = abap_false.
    DATA(l_read) = abap_true.
    DATA(l_search) = abap_false.
    DATA(l_update) = abap_false.
    DATA(l_delete) = abap_false.


    CASE abap_true.

      WHEN l_create.

        l_response = me->create(
                       i_structure_name    = 'ZST_TEST_DDIF_TABL_PUT1'
                       i_short_description = 'Test Structure Create tool'
                       i_transport_request = 'NPLK900132'
                       i_package           = 'Z001'
                       i_t_components      = VALUE #( ( field_name = 'FIELD1' data_type = 'CHAR' length = '10' )
                                                      ( field_name = 'FIELD2' data_type = 'STRING' )
                                                      ( field_name = 'VAL' data_type = 'CURR' length = '13' decimals = '2' ref_field = 'CURRENCY' )
                                                      ( field_name = 'CURRENCY' data_element = 'WAERS' ) )
                     ).

      WHEN l_read.

        l_response = me->read( 'YST_AAI_FC_STRUCT_FIELDS' ).

      WHEN l_search.

        l_response = me->search(
                       i_package           = 'YAAI_FC'
*                       i_structure_name    =
*                       i_short_description =
                     ).

      WHEN l_update.

        l_response = me->update(
                       i_structure_name    = 'ZST_TEST_DDIF_TABL_PUT1'
                       i_short_description = 'Test Structure Create tool'
                       i_transport_request = 'NPLK900132'
                       i_t_components      = VALUE #( ( field_name = 'FIELD1' data_type = 'CHAR' length = '10' )
                                                      ( field_name = 'FIELD2' deletion_flag = abap_true )
                                                      ( field_name = 'VAL' data_type = 'CURR' length = '13' decimals = '2' ref_field = 'CURRENCY' )
                                                      ( field_name = 'CURRENCY' data_element = 'WAERS' )
                                                      ( field_name = 'TOTAMT' data_type = 'CURR' length = '13' decimals = '2' ref_field = 'CURRENCY' ) )
                     ).

      WHEN l_delete.

        l_response = me->delete(
                       i_structure_name    = 'ZST_TEST_DDIF_TABL_PUT'
                       i_transport_request = 'NPLK900132'
                     ).

    ENDCASE.

    out->write( l_response ).

  ENDMETHOD.


  METHOD is_active.

    SELECT SINGLE @abap_true
      FROM dd02l
      INTO @r_active
      WHERE tabname = @i_structure_name
        AND as4local = 'A'.

  ENDMETHOD.


  METHOD is_locked.

    DATA: lt_lock_entries TYPE STANDARD TABLE OF seqg3.

    DATA: l_argument TYPE seqg3-garg.

    r_locked = abap_false.

    l_argument = |{ mc_object }{ i_structure_name }|.

    CALL FUNCTION 'ENQUEUE_READ'
      EXPORTING
        guname                = '*'
        garg                  = l_argument
      TABLES
        enq                   = lt_lock_entries
      EXCEPTIONS
        communication_failure = 0
        system_failure        = 0
        OTHERS                = 0.

    READ TABLE lt_lock_entries
      TRANSPORTING NO FIELDS
      WITH KEY gobj = 'ESDICT'.

    IF sy-subrc = 0.
      r_locked = abap_true.
    ENDIF.

  ENDMETHOD.


  METHOD is_supported.

    CLEAR e_response.

    e_is_supported = abap_true.

    LOOP AT i_t_structure_fields ASSIGNING FIELD-SYMBOL(<ls_structure_field>).

      IF <ls_structure_field>-fieldname(1) = '.'. ".INCLUDE / .APPEND
        e_is_supported = abap_false.
        e_response = |Structure { i_structure_name } was not changed. Structures with includes are not supported. Update must be done manually by the ABAP developer.|.
        EXIT.
      ENDIF.

      "The fields of nested structures are read as fields of the structure itself
      IF <ls_structure_field>-datatype = 'STRU'.
        e_is_supported = abap_false.
        e_response = |Structure { i_structure_name } was not changed. Structures with nested structures (field { <ls_structure_field>-fieldname }) are not supported. Update must be done manually by the ABAP developer.|.
        EXIT.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.


  METHOD read.

    DATA lt_structure_fields TYPE STANDARD TABLE OF dd03p.

    DATA ls_structure TYPE dd02v.

    DATA l_state TYPE ddobjstate.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    SELECT tabname, as4local, as4vers
      FROM dd02l
      WHERE tabname = @l_structure_name
      AND tabclass = @mc_tabclass
      ORDER BY PRIMARY KEY
      INTO TABLE @DATA(lt_dd02l).

    IF sy-subrc <> 0.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    READ TABLE lt_dd02l INTO DATA(ls_dd01l)
      WITH KEY as4local = 'A'.

    IF sy-subrc = 0.
      l_state = 'A'.
    ELSE.
      l_state = 'M'.
    ENDIF.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_structure_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    CALL FUNCTION 'DDIF_TABL_GET'
      EXPORTING
        name          = l_structure_name
        state         = l_state
        langu         = ls_tadir-masterlang
      IMPORTING
        gotstate      = l_state
        dd02v_wa      = ls_structure
      TABLES
        dd03p_tab     = lt_structure_fields
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_structure IS INITIAL.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_current_transport_request) = me->get_current_transport_request( l_structure_name ).

    r_response = |Structure: { l_structure_name }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Description: { ls_structure-ddtext }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Package: { ls_tadir-devclass }|.

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Transport Request: { l_current_transport_request }|.
    ENDIF.

    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Fields:|.

    LOOP AT lt_structure_fields ASSIGNING FIELD-SYMBOL(<ls_structure_field>).

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Field: { <ls_structure_field>-fieldname }|.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Description: { <ls_structure_field>-ddtext }|.

      IF <ls_structure_field>-rollname IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Data Element: { <ls_structure_field>-rollname }|.
      ENDIF.

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Type: { <ls_structure_field>-datatype }|.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Length: { <ls_structure_field>-leng ALPHA = OUT }|.

      IF <ls_structure_field>-datatype = 'DEC' OR <ls_structure_field>-datatype = 'QUAN' OR <ls_structure_field>-datatype = 'CURR'.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Decimals: { <ls_structure_field>-decimals ALPHA = OUT }|.
      ENDIF.

      IF <ls_structure_field>-reffield IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Reference Table: { <ls_structure_field>-reftable }|.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - Reference Field: { <ls_structure_field>-reffield }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.


  METHOD search.

    DATA: l_structure         TYPE string,
          l_short_description TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND devclass = @l_package
        AND delflag = @space
      INTO TABLE @DATA(lt_tadir).                       "#EC CI_GENBUFF

    IF sy-subrc <> 0.
      r_response = |No structure found.|.
      RETURN.
    ENDIF.

    l_structure = |*{ i_structure_name }*|.

    l_short_description = |*{ i_short_description }*|.

    LOOP AT lt_tadir ASSIGNING FIELD-SYMBOL(<ls_tadir>).

      IF l_structure IS NOT INITIAL.

        IF NOT <ls_tadir>-obj_name CP l_structure.
          CONTINUE.
        ENDIF.

      ENDIF.

      SELECT SINGLE @abap_true
        FROM dd02l
        WHERE tabname  = @<ls_tadir>-obj_name
          AND tabclass = @mc_tabclass
        INTO @DATA(l_is_structure).

      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      SELECT SINGLE tabname, ddlanguage, ddtext
        FROM dd02v
        WHERE tabname = @<ls_tadir>-obj_name
          AND ddlanguage = @<ls_tadir>-masterlang
        INTO @DATA(ls_dd02v).

      IF sy-subrc <> 0.
        CLEAR ls_dd02v.
      ENDIF.

      IF i_short_description IS NOT INITIAL.

        IF NOT ls_dd02v-ddtext CP l_short_description.
          CONTINUE.
        ENDIF.

      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_response = |{ r_response }Structure: { <ls_tadir>-obj_name }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { ls_dd02v-ddtext }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No structure found.|.
    ENDIF.

  ENDMETHOD.


  METHOD update.

    DATA: lt_structure_fields TYPE STANDARD TABLE OF dd03p,
          lt_dd05m            TYPE STANDARD TABLE OF dd05m,
          lt_dd08v            TYPE STANDARD TABLE OF dd08v,
          lt_dd35v            TYPE STANDARD TABLE OF dd35v,
          lt_dd36m            TYPE STANDARD TABLE OF dd36m.

    DATA ls_structure TYPE dd02v.

    DATA: l_state TYPE ddobjstate VALUE 'A',
          l_rc    TYPE i.

    DATA(l_structure_name) = i_structure_name.

    l_structure_name = condense( to_upper( l_structure_name ) ).

    IF me->exists( l_structure_name ) = abap_false.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    IF me->is_locked( l_structure_name ) = abap_true.
      r_response = |Structure { l_structure_name } is locked.|.
      RETURN.
    ENDIF.

    IF me->is_active( l_structure_name ) = abap_false.
      l_state = 'M'.
    ENDIF.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_structure_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'DDIF_TABL_GET'
      EXPORTING
        name          = l_structure_name
        state         = l_state
        langu         = ls_tadir-masterlang
      IMPORTING
        dd02v_wa      = ls_structure
      TABLES
        dd03p_tab     = lt_structure_fields
        dd05m_tab     = lt_dd05m
        dd08v_tab     = lt_dd08v
        dd35v_tab     = lt_dd35v
        dd36m_tab     = lt_dd36m
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0.
      r_response = |Structure { l_structure_name } not found.|.
      RETURN.
    ENDIF.

    me->is_supported(
      EXPORTING
        i_structure_name     = l_structure_name
        i_t_structure_fields = lt_structure_fields
      IMPORTING
        e_is_supported       = DATA(l_is_supported)
        e_response           = r_response
    ).

    IF l_is_supported = abap_false.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    IF i_short_description IS NOT INITIAL.
      ls_structure-ddtext = i_short_description.
    ENDIF.

    DATA(lt_components) = i_t_components.

    LOOP AT lt_components ASSIGNING FIELD-SYMBOL(<ls_component>).
      <ls_component>-field_name = to_upper( condense( <ls_component>-field_name ) ).
    ENDLOOP.

    IF lt_components IS NOT INITIAL.

      LOOP AT lt_structure_fields ASSIGNING FIELD-SYMBOL(<ls_structure_field>).

        READ TABLE lt_components ASSIGNING <ls_component>
          WITH KEY field_name = <ls_structure_field>-fieldname.

        IF sy-subrc <> 0.

          r_response = |The field { <ls_structure_field>-fieldname } is missing. If you want to delete it send it with the deletion flag set.|.

          RETURN.

        ENDIF.

        IF <ls_component>-deletion_flag IS NOT INITIAL.
          <ls_structure_field>-fieldname = '#DELETED#'.
        ENDIF.

      ENDLOOP.

    ENDIF.

    DELETE lt_structure_fields WHERE fieldname = '#DELETED#'.

    DELETE lt_components WHERE deletion_flag IS NOT INITIAL.

    LOOP AT lt_components ASSIGNING <ls_component>.

      IF sy-tabix = 1.
        DATA(lo_aai_fc_ddic_tools) = NEW ycl_aai_fc_ddic_tools_util( ).
      ENDIF.

      DATA(l_position) = sy-tabix.

      READ TABLE lt_structure_fields ASSIGNING <ls_structure_field>
        WITH KEY fieldname = <ls_component>-field_name.

      IF sy-subrc <> 0.
        APPEND INITIAL LINE TO lt_structure_fields ASSIGNING <ls_structure_field>.
        <ls_structure_field>-tabname   = l_structure_name.
        <ls_structure_field>-fieldname = <ls_component>-field_name.
      ENDIF.

      <ls_structure_field>-position = l_position.
      <ls_structure_field>-ddlanguage = sy-langu.
      <ls_structure_field>-ddtext = <ls_component>-short_description.
      <ls_structure_field>-rollname = <ls_component>-data_element.

      IF <ls_component>-data_type IS NOT INITIAL.

        lo_aai_fc_ddic_tools->determine_data_type(
          EXPORTING
            i_data_type = <ls_component>-data_type
          IMPORTING
            e_data_type = DATA(l_data_type)
            e_error     = DATA(l_error)
        ).

        IF l_error IS INITIAL.
          <ls_structure_field>-datatype = l_data_type.
        ELSE.
          EXIT.
        ENDIF.

      ENDIF.

      <ls_structure_field>-leng = <ls_component>-length.
      <ls_structure_field>-decimals = <ls_component>-decimals.

      IF <ls_component>-ref_field IS NOT INITIAL.
        <ls_structure_field>-reftable = COND #( WHEN <ls_component>-ref_table IS NOT INITIAL
                                                THEN condense( to_upper( <ls_component>-ref_table ) )
                                                ELSE l_structure_name ).
        <ls_structure_field>-reffield = condense( to_upper( <ls_component>-ref_field ) ).
      ENDIF.

    ENDLOOP.

    IF l_error IS NOT INITIAL.
      r_response = l_error.
      RETURN.
    ENDIF.

    IF lt_structure_fields IS INITIAL.

      r_response = 'The deletion of all structure fields is not possible.'.

      RETURN.

    ENDIF.

    SORT lt_structure_fields BY position.

    LOOP AT lt_dd08v INTO DATA(ls_dd08v).
      ls_dd08v-fieldname = to_upper( condense( ls_dd08v-fieldname ) ).
      READ TABLE lt_structure_fields WITH KEY fieldname = ls_dd08v-fieldname TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        DELETE lt_dd05m WHERE fieldname = ls_dd08v-fieldname.
        DELETE lt_dd08v WHERE fieldname = ls_dd08v-fieldname.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_dd35v INTO DATA(ls_dd35v).
      IF ls_dd35v-fieldname IS INITIAL.   " structure-level search help: keep it
        CONTINUE.
      ENDIF.
      ls_dd35v-fieldname = to_upper( condense( ls_dd35v-fieldname ) ).
      READ TABLE lt_structure_fields WITH KEY fieldname = ls_dd35v-fieldname TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        DELETE lt_dd36m WHERE fieldname = ls_dd35v-fieldname.
        DELETE lt_dd35v WHERE fieldname = ls_dd35v-fieldname.
      ENDIF.
    ENDLOOP.

    CALL FUNCTION 'DDIF_TABL_PUT'
      EXPORTING
        name              = ls_structure-tabname
        dd02v_wa          = ls_structure
      TABLES
        dd03p_tab         = lt_structure_fields
        dd05m_tab         = lt_dd05m
        dd08v_tab         = lt_dd08v
        dd35v_tab         = lt_dd35v
        dd36m_tab         = lt_dd36m
      EXCEPTIONS
        tabl_not_found    = 1
        name_inconsistent = 2
        tabl_inconsistent = 3
        put_failure       = 4
        put_refused       = 5
        OTHERS            = 6.

    IF sy-subrc <> 0.
      r_response = |An error occurred while updating the structure { l_structure_name }.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'DDIF_TABL_ACTIVATE'
      EXPORTING
        name        = ls_structure-tabname
      IMPORTING
        rc          = l_rc
      EXCEPTIONS
        not_found   = 1
        put_failure = 2
        OTHERS      = 3.

    IF sy-subrc <> 0 OR l_rc > 4.
      r_response = |An error occurred while activating the structure { l_structure_name }.{ cl_abap_char_utilities=>newline }|.

      DATA(l_messages) = NEW ycl_aai_fc_ddic_tools_util( )->get_activation_log( i_object      = mc_object
                                                                                i_object_name = l_structure_name ).

      IF l_messages IS NOT INITIAL.
        r_response = |{ r_response }{ l_messages }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      DATA(l_inactive) = abap_true.
    ENDIF.

    COMMIT WORK.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_structure_name )
        i_object_class = 'DICT'
        i_package = ls_tadir-devclass
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |{ r_response }Structure { l_structure_name } updated but it was not possible to add it to the transport request { l_transport_request }.|.
      RETURN.
    ENDIF.

    IF l_inactive = abap_false.
      r_response = |Structure { l_structure_name } updated successfully.|.
    ELSE.
      r_response = |{ r_response }Structure { l_structure_name } updated but not activated.|.
    ENDIF.

  ENDMETHOD.
ENDCLASS.

