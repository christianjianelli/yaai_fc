CLASS ycl_aai_fc_domain_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'DOMA'.

    "The change flags distinguish initial values (e.g. no decimals) from values that must be kept
    TYPES: BEGIN OF ty_change_s,
             domain_name           TYPE yde_aai_fc_domain,
             transport_request     TYPE yde_aai_fc_transport_request,
             short_description     TYPE as4text,
             data_type             TYPE yde_aai_fc_data_type,
             length                TYPE yde_aai_fc_length,
             decimals              TYPE yde_aai_fc_decimals,
             case_sensitive        TYPE yde_aai_fc_case_sensitive,
             t_fixed_values        TYPE ytt_aai_fc_domain_fixed_val,
             change_length         TYPE abap_bool,
             change_decimals       TYPE abap_bool,
             change_case_sensitive TYPE abap_bool,
             change_fixed_values   TYPE abap_bool,
           END OF ty_change_s.

    METHODS create
      IMPORTING
                i_domain_name       TYPE yde_aai_fc_domain
                i_short_description TYPE as4text
                i_data_type         TYPE yde_aai_fc_data_type
                i_length            TYPE yde_aai_fc_length OPTIONAL
                i_decimals          TYPE yde_aai_fc_decimals OPTIONAL
                i_case_sensitive    TYPE yde_aai_fc_case_sensitive OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
                i_t_fixed_values    TYPE ytt_aai_fc_domain_fixed_val OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_domain_name     TYPE yde_aai_fc_domain
      RETURNING VALUE(r_response) TYPE string.

    METHODS update
      IMPORTING
                i_domain_name       TYPE yde_aai_fc_domain
                i_short_description TYPE as4text OPTIONAL
                i_data_type         TYPE yde_aai_fc_data_type OPTIONAL
                i_length            TYPE yde_aai_fc_length OPTIONAL
                i_decimals          TYPE yde_aai_fc_decimals OPTIONAL
                i_case_sensitive    TYPE yde_aai_fc_case_sensitive OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_t_fixed_values    TYPE ytt_aai_fc_domain_fixed_val OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS change
      IMPORTING
                i_s_change        TYPE ty_change_s
      RETURNING VALUE(r_response) TYPE string.

    METHODS delete
      IMPORTING
                i_domain_name       TYPE yde_aai_fc_domain
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_domain_name       TYPE yde_aai_fc_domain OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS activate
      IMPORTING
                i_domain_name     TYPE yde_aai_fc_domain
      RETURNING VALUE(r_response) TYPE string.

    METHODS set_translation
      IMPORTING
                i_domain_name       TYPE yde_aai_fc_domain
                i_transport_request TYPE yde_aai_fc_transport_request
                i_language          TYPE spras
                i_short_description TYPE as4text
                i_t_fixed_values    TYPE ytt_aai_fc_domain_fixed_val
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_translation
      IMPORTING
                i_domain_name     TYPE yde_aai_fc_domain
                i_language        TYPE spras
      RETURNING VALUE(r_response) TYPE string.

    METHODS exists
      IMPORTING
                i_domain_name   TYPE yde_aai_fc_domain
      RETURNING VALUE(r_exists) TYPE abap_bool.

    METHODS is_locked
      IMPORTING
                i_domain_name   TYPE yde_aai_fc_domain
      RETURNING VALUE(r_locked) TYPE abap_bool.

    "Active means that there is an active version and no newer inactive version
    METHODS is_active
      IMPORTING
                i_domain_name   TYPE yde_aai_fc_domain
      RETURNING VALUE(r_active) TYPE abap_bool.

    METHODS get_current_transport_request
      IMPORTING
                i_domain_name     TYPE yde_aai_fc_domain
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES ty_dd07v_t TYPE STANDARD TABLE OF dd07v WITH DEFAULT KEY.

    CONSTANTS mc_newline TYPE c LENGTH 1 VALUE cl_abap_char_utilities=>newline.

    METHODS _build_fixed_values
      IMPORTING
        i_domain_name    TYPE yde_aai_fc_domain
        i_language       TYPE spras
        i_t_fixed_values TYPE ytt_aai_fc_domain_fixed_val
      EXPORTING
        e_t_dd07v        TYPE ty_dd07v_t
        e_error          TYPE string.

    METHODS _put
      IMPORTING
        i_s_domain       TYPE dd01v
        i_t_fixed_values TYPE ty_dd07v_t
      EXPORTING
        e_error          TYPE string.

    METHODS _activate
      IMPORTING
        i_domain_name TYPE yde_aai_fc_domain
      EXPORTING
        e_active      TYPE abap_bool
        e_messages    TYPE string.

    METHODS _get_activation_log
      IMPORTING
                i_domain_name     TYPE yde_aai_fc_domain
      RETURNING VALUE(r_messages) TYPE string.

    METHODS _get_system_message
      RETURNING VALUE(r_message) TYPE string.

    METHODS _determine_language
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_language) TYPE spras.

ENDCLASS.



CLASS ycl_aai_fc_domain_tools IMPLEMENTATION.

  METHOD create.

    DATA ls_domain TYPE dd01v.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF l_domain_name IS INITIAL.
      r_response = |The domain was not created. The domain name is missing.|.
      RETURN.
    ENDIF.

    IF NOT matches( val = l_domain_name regex = '(/[A-Z0-9_]+/)?[A-Z][A-Z0-9_]*' ).
      r_response = |Domain { l_domain_name } was not created. The name is invalid. Only letters, digits, underscores and a namespace (/NAMESPACE/) are allowed.|.
      RETURN.
    ENDIF.

    SELECT SINGLE @abap_true
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_domain_name
        AND delflag = @space
      INTO @DATA(l_exists).

    IF sy-subrc = 0 OR me->exists( l_domain_name ) = abap_true.
      r_response = |The domain { l_domain_name } already exists.|.
      RETURN.
    ENDIF.

    IF i_short_description IS INITIAL.
      r_response = |Domain { l_domain_name } was not created. The short description is missing.|.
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

    "The package is checked before the domain is saved. Otherwise, a domain without package would remain
    SELECT SINGLE @abap_true
      FROM tdevc
      WHERE devclass = @l_package
      INTO @DATA(l_package_exists).

    IF sy-subrc <> 0.
      r_response = |Domain { l_domain_name } was not created. The package { l_package } does not exist.|.
      RETURN.
    ENDIF.

    NEW ycl_aai_fc_ddic_tools_util( )->determine_data_type(
      EXPORTING
        i_data_type = i_data_type
      IMPORTING
        e_data_type = DATA(l_data_type)
        e_error     = DATA(l_error)
    ).

    IF l_data_type IS INITIAL.
      r_response = l_error.
      RETURN.
    ENDIF.

    IF i_length < 0 OR i_decimals < 0.
      r_response = |Domain { l_domain_name } was not created. Length and decimals cannot be negative.|.
      RETURN.
    ENDIF.

    me->_build_fixed_values(
      EXPORTING
        i_domain_name    = l_domain_name
        i_language       = sy-langu
        i_t_fixed_values = i_t_fixed_values
      IMPORTING
        e_t_dd07v        = DATA(lt_fixed_values)
        e_error          = l_error
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Domain { l_domain_name } was not created. { l_error }|.
      RETURN.
    ENDIF.

    "The output length is calculated by SAP during the activation
    ls_domain-domname = l_domain_name.
    ls_domain-ddlanguage = sy-langu.
    ls_domain-dommaster = sy-langu.
    ls_domain-ddtext = i_short_description.
    ls_domain-as4user = sy-uname.
    ls_domain-as4date = sy-datum.
    ls_domain-as4time = sy-uzeit.
    ls_domain-datatype = l_data_type.
    ls_domain-leng = i_length.
    ls_domain-decimals = i_decimals.
    ls_domain-lowercase = i_case_sensitive.

    me->_put(
      EXPORTING
        i_s_domain       = ls_domain
        i_t_fixed_values = lt_fixed_values
      IMPORTING
        e_error          = l_error
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Domain { l_domain_name } was not created. { l_error }|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'TR_TADIR_INTERFACE'
      EXPORTING
        wi_test_modus                  = ' '
        wi_tadir_pgmid                 = mc_pgmid
        wi_tadir_object                = mc_object
        wi_tadir_obj_name              = CONV sobj_name( l_domain_name )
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

      l_error = me->_get_system_message( ).

      ROLLBACK WORK.                                   "#EC CI_ROLLBACK

      r_response = |Domain { l_domain_name } was not created. The package assignment failed. { l_error }|.

      IF me->exists( l_domain_name ) = abap_true.
        r_response = |{ r_response }{ mc_newline }An inactive version without package assignment remains and must be deleted manually by the ABAP developer.|.
      ENDIF.

      RETURN.

    ENDIF.

    me->_activate(
      EXPORTING
        i_domain_name = l_domain_name
      IMPORTING
        e_active      = DATA(l_active)
        e_messages    = DATA(l_messages)
    ).

    COMMIT WORK.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_domain_name )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_active = abap_true.
      r_response = |Domain { l_domain_name } created successfully.|.
    ELSE.
      r_response = |Domain { l_domain_name } created but not activated.|.
    ENDIF.

    IF l_inserted = abap_false.
      r_response = |{ r_response }{ mc_newline }It was not possible to add it to the transport request { l_transport_request }.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD read.

    DATA lt_fixed_values TYPE ty_dd07v_t.

    DATA ls_domain TYPE dd01v.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF me->exists( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } not found.|.
      RETURN.
    ENDIF.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_domain_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    "State M returns the newest version, including inactive changes
    CALL FUNCTION 'DDIF_DOMA_GET'
      EXPORTING
        name          = l_domain_name
        state         = 'M'
        langu         = ls_tadir-masterlang
      IMPORTING
        dd01v_wa      = ls_domain
      TABLES
        dd07v_tab     = lt_fixed_values
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_domain IS INITIAL.
      r_response = |Error while reading domain { l_domain_name }.|.
      RETURN.
    ENDIF.

    DATA(l_current_transport_request) = me->get_current_transport_request( l_domain_name ).

    r_response = |Domain: { l_domain_name }|.
    r_response = |{ r_response }{ mc_newline }Description: { ls_domain-ddtext }|.
    r_response = |{ r_response }{ mc_newline }Package: { ls_tadir-devclass }|.

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Transport Request: { l_current_transport_request }|.
    ENDIF.

    r_response = |{ r_response }{ mc_newline }Type: { ls_domain-datatype }|.
    r_response = |{ r_response }{ mc_newline }Length: { CONV i( ls_domain-leng ) }|.

    IF ls_domain-datatype = 'DEC' OR ls_domain-datatype = 'QUAN' OR ls_domain-datatype = 'CURR' OR ls_domain-decimals <> 0.
      r_response = |{ r_response }{ mc_newline }Decimals: { CONV i( ls_domain-decimals ) }|.
    ENDIF.

    r_response = |{ r_response }{ mc_newline }Output Length: { CONV i( ls_domain-outputlen ) }|.
    r_response = |{ r_response }{ mc_newline }Case Sensitive: { COND string( WHEN ls_domain-lowercase = abap_true THEN 'Yes' ELSE 'No' ) }|.

    IF ls_domain-signflag = abap_true.
      r_response = |{ r_response }{ mc_newline }Sign: Yes|.
    ENDIF.

    IF ls_domain-convexit IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Conversion Routine: { ls_domain-convexit }|.
    ENDIF.

    IF ls_domain-entitytab IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Value Table: { ls_domain-entitytab }|.
    ENDIF.

    IF me->is_active( l_domain_name ) = abap_false.
      r_response = |{ r_response }{ mc_newline }WARNING: the domain has inactive changes, which are shown here.|.
    ENDIF.

    IF lt_fixed_values IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Fixed values:|.
    ENDIF.

    LOOP AT lt_fixed_values ASSIGNING FIELD-SYMBOL(<ls_fixed_value>).

      r_response = |{ r_response }{ mc_newline } Value: { <ls_fixed_value>-domvalue_l }|.

      IF <ls_fixed_value>-domvalue_h IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline } Upper Limit: { <ls_fixed_value>-domvalue_h }|.
      ENDIF.

      r_response = |{ r_response }{ mc_newline } Short Description: { <ls_fixed_value>-ddtext }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD update.

    "This method is called by the chat, which always passes all parameters. Initial values cannot be
    "distinguished from missing ones, so they are kept unchanged, except for the case sensitive flag.
    r_response = me->change( VALUE #( domain_name           = i_domain_name
                                      transport_request     = i_transport_request
                                      short_description     = i_short_description
                                      data_type             = i_data_type
                                      length                = i_length
                                      decimals              = i_decimals
                                      case_sensitive        = i_case_sensitive
                                      t_fixed_values        = i_t_fixed_values
                                      change_length         = xsdbool( i_length IS NOT INITIAL )
                                      change_decimals       = xsdbool( i_decimals IS NOT INITIAL )
                                      change_case_sensitive = abap_true
                                      change_fixed_values   = xsdbool( i_t_fixed_values IS NOT INITIAL ) ) ).

  ENDMETHOD.

  METHOD change.

    DATA lt_fixed_values TYPE ty_dd07v_t.

    DATA ls_domain TYPE dd01v.

    DATA l_error TYPE string.

    DATA(l_domain_name) = i_s_change-domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF me->exists( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = i_s_change-transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    SELECT SINGLE masterlang, devclass, srcsystem, genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_domain_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Domain { l_domain_name } was not updated. It is not assigned to a package.|.
      RETURN.
    ENDIF.

    IF ls_tadir-genflag IS NOT INITIAL.
      r_response = |Domain { l_domain_name } was not updated. Generated domains are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF ls_tadir-srcsystem = 'SAP'.
      r_response = |Domain { l_domain_name } was not updated. Changing it would be a modification of an SAP object.|.
      RETURN.
    ENDIF.

    IF me->is_locked( l_domain_name ) = abap_true.
      r_response = |Domain { l_domain_name } is locked.|.
      RETURN.
    ENDIF.

    "State M returns the newest version. Inactive changes would be lost if the active version was used
    CALL FUNCTION 'DDIF_DOMA_GET'
      EXPORTING
        name          = l_domain_name
        state         = 'M'
        langu         = ls_tadir-masterlang
      IMPORTING
        dd01v_wa      = ls_domain
      TABLES
        dd07v_tab     = lt_fixed_values
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_domain IS INITIAL.
      r_response = |Error while reading domain { l_domain_name }.|.
      RETURN.
    ENDIF.

    IF ls_domain-appendname IS NOT INITIAL OR ls_domain-appexist IS NOT INITIAL.
      r_response = |Domain { l_domain_name } was not updated. Domains with fixed value appends are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    DATA(ls_domain_old) = ls_domain.

    IF i_s_change-data_type IS NOT INITIAL.

      NEW ycl_aai_fc_ddic_tools_util( )->determine_data_type(
        EXPORTING
          i_data_type = i_s_change-data_type
        IMPORTING
          e_data_type = DATA(l_data_type)
          e_error     = l_error
      ).

      IF l_data_type IS INITIAL.
        r_response = l_error.
        RETURN.
      ENDIF.

      ls_domain-datatype = l_data_type.

    ENDIF.

    IF i_s_change-length < 0 OR i_s_change-decimals < 0.
      r_response = |Domain { l_domain_name } was not updated. Length and decimals cannot be negative.|.
      RETURN.
    ENDIF.

    IF i_s_change-short_description IS NOT INITIAL.
      ls_domain-ddtext = i_s_change-short_description.
    ENDIF.

    IF i_s_change-change_length = abap_true.
      ls_domain-leng = i_s_change-length.
    ENDIF.

    IF i_s_change-change_decimals = abap_true.
      ls_domain-decimals = i_s_change-decimals.
    ENDIF.

    IF i_s_change-change_case_sensitive = abap_true.
      ls_domain-lowercase = i_s_change-case_sensitive.
    ENDIF.

    "The output length depends on the type, length and decimals. If initial, it is calculated by SAP
    IF ls_domain-datatype <> ls_domain_old-datatype OR
       ls_domain-leng <> ls_domain_old-leng OR
       ls_domain-decimals <> ls_domain_old-decimals.
      CLEAR ls_domain-outputlen.
    ENDIF.

    ls_domain-ddlanguage = ls_tadir-masterlang.
    ls_domain-as4user = sy-uname.
    ls_domain-as4date = sy-datum.
    ls_domain-as4time = sy-uzeit.

    IF i_s_change-change_fixed_values = abap_true.

      me->_build_fixed_values(
        EXPORTING
          i_domain_name    = l_domain_name
          i_language       = ls_tadir-masterlang
          i_t_fixed_values = i_s_change-t_fixed_values
        IMPORTING
          e_t_dd07v        = lt_fixed_values
          e_error          = l_error
      ).

      IF l_error IS NOT INITIAL.
        r_response = |Domain { l_domain_name } was not updated. { l_error }|.
        RETURN.
      ENDIF.

    ENDIF.

    "The domain is only changed if the change can be recorded
    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_domain_name )
        i_object_class = 'DICT'
        i_package = ls_tadir-devclass
        i_language = ls_tadir-masterlang
      IMPORTING
        e_transport_request = DATA(l_recorded_in)
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |Domain { l_domain_name } was not updated. It was not possible to add it to the transport request { l_transport_request }. { me->_get_system_message( ) }|.
      RETURN.
    ENDIF.

    me->_put(
      EXPORTING
        i_s_domain       = ls_domain
        i_t_fixed_values = lt_fixed_values
      IMPORTING
        e_error          = l_error
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Domain { l_domain_name } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    me->_activate(
      EXPORTING
        i_domain_name = l_domain_name
      IMPORTING
        e_active      = DATA(l_active)
        e_messages    = DATA(l_messages)
    ).

    COMMIT WORK.

    IF l_active = abap_true.
      r_response = |Domain { l_domain_name } updated successfully.|.
    ELSE.
      r_response = |Domain { l_domain_name } updated but not activated. The changes are saved as inactive.|.
    ENDIF.

    IF l_recorded_in IS NOT INITIAL AND l_recorded_in <> l_transport_request.
      r_response = |{ r_response }{ mc_newline }The change was recorded in the transport request { l_recorded_in }, where the domain is locked.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD delete.

    DATA lt_objects_with_references TYPE STANDARD TABLE OF dcobjbez.

    DATA l_deleted TYPE abap_bool.

    CLEAR r_response.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF me->exists( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } not found.|.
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
        AND obj_name = @l_domain_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    CALL FUNCTION 'DDIF_OBJECT_DELETE'
      EXPORTING
        type                    = mc_object
        name                    = l_domain_name
      IMPORTING
        deleted                 = l_deleted
      TABLES
        objects_with_references = lt_objects_with_references
      EXCEPTIONS
        illegal_input           = 1
        no_authority            = 2
        OTHERS                  = 3.

    IF sy-subrc <> 0 OR l_deleted IS INITIAL.

      r_response = |Domain { l_domain_name } was not deleted.|.

      LOOP AT lt_objects_with_references ASSIGNING FIELD-SYMBOL(<ls_objects_with_references>).

        IF sy-tabix = 1.
          r_response = |{ r_response }{ mc_newline }The domain { l_domain_name } is still being referenced by the following object(s):|.
        ENDIF.

        r_response = |{ r_response }{ mc_newline } - Object Name: { <ls_objects_with_references>-name } Type: { <ls_objects_with_references>-type } |.

      ENDLOOP.

      RETURN.
    ENDIF.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_domain_name )
        i_object_class = 'DICT'
        i_package = ls_tadir-devclass
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_true.
      r_response = |Domain { l_domain_name } was deleted successfully.|.
    ELSE.
      r_response = |Domain { l_domain_name } was deleted but it was not possible to add it to the transport request { l_transport_request }.|.
    ENDIF.

  ENDMETHOD.

  METHOD activate.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF me->exists( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } not found.|.
      RETURN.
    ENDIF.

    IF me->is_active( l_domain_name ) = abap_true.
      r_response = |Domain { l_domain_name } is already active.|.
      RETURN.
    ENDIF.

    me->_activate(
      EXPORTING
        i_domain_name = l_domain_name
      IMPORTING
        e_active      = DATA(l_active)
        e_messages    = DATA(l_messages)
    ).

    COMMIT WORK.

    IF l_active = abap_true.
      r_response = |Domain { l_domain_name } activated successfully.|.
    ELSE.
      r_response = |Domain { l_domain_name } was not activated.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD search.

    DATA: l_domain_name       TYPE string,
          l_short_description TYPE string,
          l_description       TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT a~obj_name AS name, a~masterlang, b~as4local, b~datatype, b~leng, b~decimals
      FROM tadir AS a INNER JOIN dd01l AS b
      ON b~domname = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_domains).                     "#EC CI_GENBUFF #EC CI_BUFFJOIN

    IF sy-subrc <> 0.
      r_response = |No domain found in package { l_package }.|.
      RETURN.
    ENDIF.

    "The active version comes first. Inactive versions are only used for domains that were never activated
    SORT lt_domains BY name as4local.

    DELETE ADJACENT DUPLICATES FROM lt_domains COMPARING name.

    SELECT a~obj_name AS name, b~ddlanguage, b~as4local, b~ddtext
      FROM tadir AS a INNER JOIN dd01t AS b
      ON b~domname = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF #EC CI_BUFFJOIN

    SORT lt_texts BY name as4local ddlanguage.

    l_domain_name = |*{ condense( i_domain_name ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_domains ASSIGNING FIELD-SYMBOL(<ls_domain>).

      IF i_domain_name IS NOT INITIAL AND NOT <ls_domain>-name CP l_domain_name.
        CONTINUE.
      ENDIF.

      "Description in the original language or, if there is none, in any other language
      l_description = VALUE #( lt_texts[ name = <ls_domain>-name
                                         as4local = <ls_domain>-as4local
                                         ddlanguage = <ls_domain>-masterlang ]-ddtext
                               DEFAULT VALUE #( lt_texts[ name = <ls_domain>-name ]-ddtext OPTIONAL ) ).

      IF i_short_description IS NOT INITIAL AND NOT l_description CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline }{ mc_newline }|.
      ENDIF.

      r_response = |{ r_response }Domain: { <ls_domain>-name }{ mc_newline }|.
      r_response = |{ r_response }Description: { l_description }{ mc_newline }|.
      r_response = |{ r_response }Type: { <ls_domain>-datatype }{ mc_newline }|.
      r_response = |{ r_response }Length: { CONV i( <ls_domain>-leng ) }|.

      IF <ls_domain>-datatype = 'DEC' OR <ls_domain>-datatype = 'QUAN' OR <ls_domain>-datatype = 'CURR' OR <ls_domain>-decimals <> 0.
        r_response = |{ r_response }{ mc_newline }Decimals: { CONV i( <ls_domain>-decimals ) }|.
      ENDIF.

      IF <ls_domain>-as4local <> 'A'.
        r_response = |{ r_response }{ mc_newline }WARNING: the domain is not active.|.
      ENDIF.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No domain matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD get_translation.

    DATA lt_fixed_values TYPE ty_dd07v_t.

    DATA ls_domain TYPE dd01v.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF me->exists( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'DDIF_DOMA_GET'
      EXPORTING
        name          = l_domain_name
        state         = 'M'
        langu         = l_language
      IMPORTING
        dd01v_wa      = ls_domain
      TABLES
        dd07v_tab     = lt_fixed_values
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_domain IS INITIAL.
      r_response = |Error while reading domain { l_domain_name }.|.
      RETURN.
    ENDIF.

    SELECT SINGLE sptxt
      FROM t002t
      WHERE spras = @sy-langu
        AND sprsl = @l_language
      INTO @DATA(l_language_description).

    r_response = |Domain: { l_domain_name }|.
    r_response = |{ r_response }{ mc_newline }Language: { l_language_description }|.
    r_response = |{ r_response }{ mc_newline }Short Description: { COND string( WHEN ls_domain-ddtext IS INITIAL THEN `(not translated)` ELSE ls_domain-ddtext ) }|.

    IF lt_fixed_values IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Fixed Values:|.
    ENDIF.

    LOOP AT lt_fixed_values ASSIGNING FIELD-SYMBOL(<ls_fixed_value>).

      r_response = |{ r_response }{ mc_newline }Value: { <ls_fixed_value>-domvalue_l } |.

      IF <ls_fixed_value>-domvalue_h IS NOT INITIAL.
        r_response = |{ r_response }Upper Limit: { <ls_fixed_value>-domvalue_h } |.
      ENDIF.

      r_response = |{ r_response }Text: { COND string( WHEN <ls_fixed_value>-ddtext IS INITIAL THEN `(not translated)` ELSE <ls_fixed_value>-ddtext ) }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD set_translation.

    DATA: lt_pcx_s1      TYPE STANDARD TABLE OF lxe_pcx_s1,
          lt_pcx_s1_valu TYPE STANDARD TABLE OF lxe_pcx_s1,
          lt_e071        TYPE trwbo_t_e071.

    DATA: l_custmnr  TYPE lxecustmnr VALUE '999999',
          l_objtype  TYPE trobjtype VALUE mc_object,
          l_objname  TYPE lxeobjname,
          l_status   TYPE lxestatprc,
          l_error    TYPE lxestring,
          l_textkey  TYPE lxe_pcx_s1-textkey,
          l_position TYPE n LENGTH 5,
          l_unknown  TYPE string.

    CLEAR r_response.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    l_objname = l_domain_name.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_domain_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Domain { l_domain_name } not found.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    IF l_language = ls_tadir-masterlang.
      r_response = |Domain { l_domain_name } was not translated. The target language is the original language of the domain. Update the domain instead.|.
      RETURN.
    ENDIF.

    IF i_short_description IS INITIAL AND i_t_fixed_values IS INITIAL.
      r_response = |Domain { l_domain_name } was not translated. There are no texts to translate.|.
      RETURN.
    ENDIF.

    IF me->is_active( l_domain_name ) = abap_false.
      r_response = |Domain { l_domain_name } was not translated. It has inactive changes. Activate it first.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    SELECT language, r3_lang
      FROM lxe_t002x
      WHERE r3_lang = @ls_tadir-masterlang
      AND is_r3_lang = 'X'
      AND langshort <> ''
      INTO @DATA(ls_source_language)
      UP TO 1 ROWS.
    ENDSELECT.

    SELECT language, r3_lang, langshort
      FROM lxe_t002x
      WHERE r3_lang = @l_language
      AND is_r3_lang = 'X'
      AND langshort <> ''
      INTO @DATA(ls_target_language)
      UP TO 1 ROWS.
    ENDSELECT.

    IF ls_source_language IS INITIAL OR ls_target_language IS INITIAL.
      r_response = |Domain { l_domain_name } was not translated. The language is not supported by the SAP translation tools.|.
      RETURN.
    ENDIF.

    "Read and check everything before the first text is changed
    IF i_short_description IS NOT INITIAL.

      CALL FUNCTION 'LXE_OBJ_TEXT_PAIR_READ'
        EXPORTING
          t_lang    = ls_target_language-language
          s_lang    = ls_source_language-language
          custmnr   = l_custmnr
          objtype   = l_objtype
          objname   = l_objname
        TABLES
          lt_pcx_s1 = lt_pcx_s1.

      IF lt_pcx_s1 IS INITIAL.
        r_response = |Domain { l_domain_name } was not translated. The short description could not be read in the original language.|.
        RETURN.
      ENDIF.

      LOOP AT lt_pcx_s1 ASSIGNING FIELD-SYMBOL(<ls_pcx_s1>).
        <ls_pcx_s1>-t_text = i_short_description.
      ENDLOOP.

    ENDIF.

    IF i_t_fixed_values IS NOT INITIAL.

      CALL FUNCTION 'LXE_OBJ_TEXT_PAIR_READ_VALU'
        EXPORTING
          t_r3_lang = l_language
          s_r3_lang = ls_tadir-masterlang
          objtype   = 'VALU'
          objname   = l_objname
          read_only = ' '
        IMPORTING
          pstatus   = l_status
        TABLES
          lt_pcx_s1 = lt_pcx_s1_valu.

      SELECT valpos, as4vers, domvalue_l
        FROM dd07t
        WHERE domname = @l_domain_name
          AND ddlanguage = @ls_tadir-masterlang
          AND as4local = 'A'
        INTO TABLE @DATA(lt_dd07t).

      SORT lt_dd07t BY valpos as4vers.

      DELETE ADJACENT DUPLICATES FROM lt_dd07t COMPARING valpos.

      LOOP AT i_t_fixed_values ASSIGNING FIELD-SYMBOL(<ls_fixed_value>).

        "The text key contains the position in the list of texts, which can differ from VALPOS
        l_position = line_index( lt_dd07t[ domvalue_l = <ls_fixed_value>-value ] ).

        l_textkey = 'DDTEXT'.
        l_textkey+10(5) = l_position.

        READ TABLE lt_pcx_s1_valu ASSIGNING FIELD-SYMBOL(<ls_pcx_s1_valu>)
          WITH KEY textkey = l_textkey.

        IF sy-subrc = 0.
          <ls_pcx_s1_valu>-t_text = <ls_fixed_value>-description.
        ELSE.
          l_unknown = |{ l_unknown }{ mc_newline } - { <ls_fixed_value>-value }|.
        ENDIF.

      ENDLOOP.

      IF l_unknown IS NOT INITIAL.
        r_response = |Domain { l_domain_name } was not translated. These fixed values do not exist or have no description in the original language:{ l_unknown }|.
        RETURN.
      ENDIF.

    ENDIF.

    IF i_short_description IS NOT INITIAL.

      CLEAR l_status.

      CALL FUNCTION 'LXE_OBJ_TEXT_PAIR_WRITE'
        EXPORTING
          s_lang    = ls_source_language-language
          t_lang    = ls_target_language-language
          custmnr   = l_custmnr
          objtype   = l_objtype
          objname   = l_objname
        IMPORTING
          pstatus   = l_status
          err_msg   = l_error
        TABLES
          lt_pcx_s1 = lt_pcx_s1.

      IF l_status <> 'S'.
        r_response = |Error updating the translation of the short description. Domain: { l_domain_name }. Target language: { ls_target_language-langshort }. { l_error }|.
        RETURN.
      ENDIF.

    ENDIF.

    IF i_t_fixed_values IS NOT INITIAL.

      CLEAR l_status.

      CALL FUNCTION 'LXE_OBJ_TEXT_WRITE_VALU'
        EXPORTING
          r3_lang   = l_language
          objtype   = 'VALU'
          objname   = l_objname
        IMPORTING
          pstatus   = l_status
        TABLES
          lt_pcx_s1 = lt_pcx_s1_valu.

      IF l_status <> 'S'.
        r_response = |Error updating the translation of the fixed values. Domain: { l_domain_name }. Target language: { ls_target_language-langshort }.|.
        RETURN.
      ENDIF.

    ENDIF.

    lt_e071 = VALUE #( ( trkorr = l_transport_request
                         pgmid = 'LANG'
                         object = 'DOMD'
                         obj_name = l_domain_name
                         lang = l_language ) ).

    DATA(l_success) = lo_cts_api->add_object(
      EXPORTING
        i_transport_request = l_transport_request
      CHANGING
        ch_t_e071           = lt_e071
    ).

    IF l_success = abap_true.
      r_response = |Translations updated successfully. Domain: { l_domain_name }. Target language: { ls_target_language-langshort }.|.
    ELSE.
      r_response = |Translations updated successfully but they were not added to the transport request { l_transport_request }. Domain: { l_domain_name }. Target language: { ls_target_language-langshort }.|.
    ENDIF.

  ENDMETHOD.

  METHOD exists.

    SELECT SINGLE @abap_true
      FROM dd01l
      INTO @r_exists
      WHERE domname = @i_domain_name.

  ENDMETHOD.

  METHOD is_active.

    SELECT as4local
      FROM dd01l
      WHERE domname = @i_domain_name
      INTO TABLE @DATA(lt_states).

    r_active = xsdbool( line_exists( lt_states[ as4local = 'A' ] ) AND
                        NOT line_exists( lt_states[ as4local = 'N' ] ) AND
                        NOT line_exists( lt_states[ as4local = 'L' ] ) ).

  ENDMETHOD.

  METHOD is_locked.

    DATA: lt_lock_entries TYPE STANDARD TABLE OF seqg3.

    DATA: l_argument TYPE seqg3-garg.

    r_locked = abap_false.

    l_argument = |{ mc_object }{ i_domain_name }|.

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

  METHOD get_current_transport_request.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_domain_name
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    r_response = l_transport_request.

  ENDMETHOD.

  METHOD _build_fixed_values.

    CLEAR: e_t_dd07v, e_error.

    LOOP AT i_t_fixed_values ASSIGNING FIELD-SYMBOL(<ls_fixed_value>).

      DATA(l_position) = sy-tabix.

      IF line_exists( e_t_dd07v[ domvalue_l = <ls_fixed_value>-value ] ).
        e_error = |The fixed value '{ <ls_fixed_value>-value }' is duplicated.|.
        RETURN.
      ENDIF.

      APPEND VALUE #( domname = i_domain_name
                      valpos = l_position
                      ddlanguage = i_language
                      domvalue_l = <ls_fixed_value>-value
                      domvalue_h = <ls_fixed_value>-upper_limit
                      ddtext = <ls_fixed_value>-description ) TO e_t_dd07v.

    ENDLOOP.

  ENDMETHOD.

  METHOD _put.

    CLEAR e_error.

    DATA(lt_dd07v) = i_t_fixed_values.

    CALL FUNCTION 'DDIF_DOMA_PUT'
      EXPORTING
        name              = i_s_domain-domname
        dd01v_wa          = i_s_domain
      TABLES
        dd07v_tab         = lt_dd07v
      EXCEPTIONS
        doma_not_found    = 1
        name_inconsistent = 2
        doma_inconsistent = 3
        put_failure       = 4
        put_refused       = 5
        OTHERS            = 6.

    CASE sy-subrc.
      WHEN 0.
        RETURN.
      WHEN 1.
        e_error = |The domain was not found.|.
      WHEN 2 OR 3.
        e_error = |The definition is inconsistent.|.
      WHEN 5.
        e_error = |SAP refused the change, e.g. because of missing authorization.|.
      WHEN OTHERS.
        e_error = |The definition could not be saved.|.
    ENDCASE.

  ENDMETHOD.

  METHOD _activate.

    DATA l_rc TYPE sy-subrc.

    CLEAR: e_active, e_messages.

    CALL FUNCTION 'DDIF_DOMA_ACTIVATE'
      EXPORTING
        name        = i_domain_name
      IMPORTING
        rc          = l_rc
      EXCEPTIONS
        not_found   = 1
        put_failure = 2
        OTHERS      = 3.

    IF sy-subrc <> 0.
      l_rc = 12.
    ENDIF.

    "0 - active, 4 - active with warnings, 8 and 12 - not active
    e_active = xsdbool( l_rc <= 4 ).

    IF l_rc = 0.
      RETURN.
    ENDIF.

    e_messages = me->_get_activation_log( i_domain_name ).

  ENDMETHOD.

  METHOD _get_activation_log.

    DATA lt_lines TYPE STANDARD TABLE OF trlog.

    DATA l_log_name TYPE ddprh-protname.

    CLEAR r_messages.

    l_log_name = |ACT{ mc_object }{ replace( val = i_domain_name sub = '/' with = '-' occ = 0 ) }|.

    CALL FUNCTION 'TR_READ_LOG'
      EXPORTING
        iv_log_type   = 'DB'
        iv_logname_db = l_log_name
      TABLES
        et_lines      = lt_lines
      EXCEPTIONS
        invalid_input = 1
        access_error  = 2
        OTHERS        = 3.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    LOOP AT lt_lines ASSIGNING FIELD-SYMBOL(<ls_line>)
      WHERE severity = 'A' OR severity = 'E' OR severity = 'W'.

      IF r_messages IS NOT INITIAL.
        r_messages = |{ r_messages }{ mc_newline }|.
      ENDIF.

      r_messages = |{ r_messages }{ COND string( WHEN <ls_line>-severity = 'W' THEN `Warning: ` ELSE `Error: ` ) }{ condense( <ls_line>-line ) }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_system_message.

    CLEAR r_message.

    IF sy-msgid IS INITIAL.
      RETURN.
    ENDIF.

    MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
      WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4
      INTO r_message.

  ENDMETHOD.

  METHOD _determine_language.

    CLEAR r_language.

    IF i_language IS INITIAL.
      RETURN.
    ENDIF.

    "The language key is case sensitive, e.g. I - Italian, i - Indonesian
    SELECT SINGLE spras
      FROM t002
      WHERE spras = @i_language
      INTO @r_language.

    IF sy-subrc = 0.
      RETURN.
    ENDIF.

    DATA(l_language) = i_language.

    l_language = to_upper( l_language ).

    SELECT SINGLE spras
      FROM t002
      WHERE spras = @l_language
      INTO @r_language.

  ENDMETHOD.

ENDCLASS.
