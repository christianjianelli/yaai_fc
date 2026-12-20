CLASS ycl_aai_fc_data_element_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'DTEL'.

    "The change flags distinguish initial values (e.g. no decimals) from values that must be kept
    TYPES: BEGIN OF ty_change_s,
             data_element_name TYPE yde_aai_fc_data_element,
             transport_request TYPE yde_aai_fc_transport_request,
             short_description TYPE as4text,
             domain_name       TYPE yde_aai_fc_domain,
             data_type         TYPE yde_aai_fc_data_type,
             length            TYPE yde_aai_fc_length,
             decimals          TYPE yde_aai_fc_decimals,
             label_short       TYPE scrtext_s,
             label_medium      TYPE scrtext_m,
             label_long        TYPE scrtext_l,
             label_heading     TYPE reptext,
             change_length     TYPE abap_bool,
             change_decimals   TYPE abap_bool,
           END OF ty_change_s.

    METHODS create
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
                i_short_description TYPE as4text
                i_domain_name       TYPE yde_aai_fc_domain OPTIONAL
                i_data_type         TYPE yde_aai_fc_data_type OPTIONAL
                i_length            TYPE yde_aai_fc_length OPTIONAL
                i_decimals          TYPE yde_aai_fc_decimals OPTIONAL
                i_label_short       TYPE scrtext_s
                i_label_medium      TYPE scrtext_m
                i_label_long        TYPE scrtext_l
                i_label_heading     TYPE reptext
                i_transport_request TYPE yde_aai_fc_transport_request
                i_package           TYPE packname
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_response)   TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_data_element_name TYPE yde_aai_fc_data_element OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
                i_short_description TYPE as4text OPTIONAL
                i_domain_name       TYPE yde_aai_fc_domain OPTIONAL
                i_data_type         TYPE yde_aai_fc_data_type OPTIONAL
                i_length            TYPE yde_aai_fc_length OPTIONAL
                i_decimals          TYPE yde_aai_fc_decimals OPTIONAL
                i_label_short       TYPE scrtext_s OPTIONAL
                i_label_medium      TYPE scrtext_m OPTIONAL
                i_label_long        TYPE scrtext_l OPTIONAL
                i_label_heading     TYPE reptext OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS change
      IMPORTING
                i_s_change        TYPE ty_change_s
      RETURNING VALUE(r_response) TYPE string.

    METHODS delete
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS activate
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_response)   TYPE string.

    METHODS set_translation
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
                i_transport_request TYPE yde_aai_fc_transport_request
                i_language          TYPE spras
                i_short_description TYPE as4text
                i_label_short       TYPE scrtext_s
                i_label_medium      TYPE scrtext_m
                i_label_long        TYPE scrtext_l
                i_label_heading     TYPE reptext
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_translation
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
                i_language          TYPE spras
      RETURNING VALUE(r_response)   TYPE string.

    METHODS exists
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_exists)     TYPE abap_bool.

    METHODS is_locked
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_locked)     TYPE abap_bool.

    "Active means that there is an active version and no newer inactive version
    METHODS is_active
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_active)     TYPE abap_bool.

    METHODS get_current_transport_request
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_response)   TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS mc_newline TYPE c LENGTH 1 VALUE cl_abap_char_utilities=>newline.

    "Values of DD04L-REFKIND
    CONSTANTS: mc_refkind_domain    TYPE dd04v-refkind VALUE 'D',
               mc_refkind_reference TYPE dd04v-refkind VALUE 'R'.

    METHODS _set_domain
      IMPORTING
        i_domain_name     TYPE yde_aai_fc_domain
      EXPORTING
        e_error           TYPE string
      CHANGING
        ch_s_data_element TYPE dd04v.

    METHODS _set_built_in_type
      IMPORTING
        i_data_type       TYPE yde_aai_fc_data_type
        i_length          TYPE yde_aai_fc_length
        i_decimals        TYPE yde_aai_fc_decimals
        i_change_length   TYPE abap_bool
        i_change_decimals TYPE abap_bool
      EXPORTING
        e_error           TYPE string
      CHANGING
        ch_s_data_element TYPE dd04v.

    METHODS _put
      IMPORTING
        i_s_data_element TYPE dd04v
      EXPORTING
        e_error          TYPE string.

    METHODS _activate
      IMPORTING
        i_data_element_name TYPE yde_aai_fc_data_element
      EXPORTING
        e_active            TYPE abap_bool
        e_messages          TYPE string.

    METHODS _get_activation_log
      IMPORTING
                i_data_element_name TYPE yde_aai_fc_data_element
      RETURNING VALUE(r_messages)   TYPE string.

    METHODS _get_system_message
      RETURNING VALUE(r_message) TYPE string.

    METHODS _determine_language
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_language) TYPE spras.

ENDCLASS.



CLASS ycl_aai_fc_data_element_tools IMPLEMENTATION.

  METHOD create.

    DATA ls_data_element TYPE dd04v.

    DATA l_error TYPE string.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF l_data_element IS INITIAL.
      r_response = |The data element was not created. The data element name is missing.|.
      RETURN.
    ENDIF.

    IF NOT matches( val = l_data_element regex = '(/[A-Z0-9_]+/)?[A-Z][A-Z0-9_]*' ).
      r_response = |Data Element { l_data_element } was not created. The name is invalid. Only letters, digits, underscores and a namespace (/NAMESPACE/) are allowed.|.
      RETURN.
    ENDIF.

    "Data elements share the names with the other global types
    SELECT object
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object IN ( @mc_object, 'TABL', 'VIEW', 'TTYP', 'CLAS', 'INTF' )
        AND obj_name = @l_data_element
        AND delflag = @space
      ORDER BY object
      INTO TABLE @DATA(lt_objects).

    IF line_exists( lt_objects[ object = mc_object ] ) OR me->exists( l_data_element ) = abap_true.
      r_response = |The Data Element { l_data_element } already exists.|.
      RETURN.
    ENDIF.

    IF lt_objects IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not created. The name is already used by another global type ({ lt_objects[ 1 ]-object }).|.
      RETURN.
    ENDIF.

    IF i_short_description IS INITIAL.
      r_response = |Data Element { l_data_element } was not created. The short description is missing.|.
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

    "The package is checked before the data element is saved. Otherwise, a data element without package would remain
    SELECT SINGLE @abap_true
      FROM tdevc
      WHERE devclass = @l_package
      INTO @DATA(l_package_exists).

    IF sy-subrc <> 0.
      r_response = |Data Element { l_data_element } was not created. The package { l_package } does not exist.|.
      RETURN.
    ENDIF.

    IF i_domain_name IS INITIAL AND i_data_type IS INITIAL.
      r_response = |Data Element { l_data_element } was not created. A domain name or a data type is required.|.
      RETURN.
    ENDIF.

    "The output length is calculated by SAP during the activation
    ls_data_element-rollname = l_data_element.
    ls_data_element-ddlanguage = sy-langu.
    ls_data_element-dtelmaster = sy-langu.
    ls_data_element-ddtext = i_short_description.
    ls_data_element-reptext = i_label_heading.
    ls_data_element-scrtext_s = i_label_short.
    ls_data_element-scrtext_m = i_label_medium.
    ls_data_element-scrtext_l = i_label_long.
    ls_data_element-headlen = 55.
    ls_data_element-scrlen1 = 10.
    ls_data_element-scrlen2 = 20.
    ls_data_element-scrlen3 = 40.
    ls_data_element-as4user = sy-uname.
    ls_data_element-as4date = sy-datum.
    ls_data_element-as4time = sy-uzeit.

    "The domain determines the type. The data type is only used if there is no domain
    IF i_domain_name IS NOT INITIAL.

      me->_set_domain(
        EXPORTING
          i_domain_name     = i_domain_name
        IMPORTING
          e_error           = l_error
        CHANGING
          ch_s_data_element = ls_data_element
      ).

    ELSE.

      me->_set_built_in_type(
        EXPORTING
          i_data_type       = i_data_type
          i_length          = i_length
          i_decimals        = i_decimals
          i_change_length   = abap_true
          i_change_decimals = abap_true
        IMPORTING
          e_error           = l_error
        CHANGING
          ch_s_data_element = ls_data_element
      ).

    ENDIF.

    IF l_error IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not created. { l_error }|.
      RETURN.
    ENDIF.

    me->_put(
      EXPORTING
        i_s_data_element = ls_data_element
      IMPORTING
        e_error          = l_error
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not created. { l_error }|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'TR_TADIR_INTERFACE'
      EXPORTING
        wi_test_modus                  = ' '
        wi_tadir_pgmid                 = mc_pgmid
        wi_tadir_object                = mc_object
        wi_tadir_obj_name              = CONV sobj_name( l_data_element )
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

      r_response = |Data Element { l_data_element } was not created. The package assignment failed. { l_error }|.

      IF me->exists( l_data_element ) = abap_true.
        r_response = |{ r_response }{ mc_newline }An inactive version without package assignment remains and must be deleted manually by the ABAP developer.|.
      ENDIF.

      RETURN.

    ENDIF.

    me->_activate(
      EXPORTING
        i_data_element_name = l_data_element
      IMPORTING
        e_active            = DATA(l_active)
        e_messages          = DATA(l_messages)
    ).

    COMMIT WORK.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_data_element )
        i_object_class = 'DICT'
        i_package = l_package
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_active = abap_true.
      r_response = |Data Element { l_data_element } created successfully.|.
    ELSE.
      r_response = |Data Element { l_data_element } created but not activated.|.
    ENDIF.

    IF l_inserted = abap_false.
      r_response = |{ r_response }{ mc_newline }It was not possible to add it to the transport request { l_transport_request }.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD read.

    DATA ls_data_element TYPE dd04v.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF me->exists( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } not found.|.
      RETURN.
    ENDIF.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_data_element
        AND delflag = @space
      INTO @DATA(ls_tadir).

    "State M returns the newest version, including inactive changes
    CALL FUNCTION 'DDIF_DTEL_GET'
      EXPORTING
        name          = l_data_element
        state         = 'M'
        langu         = ls_tadir-masterlang
      IMPORTING
        dd04v_wa      = ls_data_element
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_data_element IS INITIAL.
      r_response = |Error while reading data element { l_data_element }.|.
      RETURN.
    ENDIF.

    DATA(l_current_transport_request) = me->get_current_transport_request( l_data_element ).

    r_response = |Data Element Name: { l_data_element }|.
    r_response = |{ r_response }{ mc_newline }Description: { ls_data_element-ddtext }|.
    r_response = |{ r_response }{ mc_newline }Package: { ls_tadir-devclass }|.

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Transport Request: { l_current_transport_request }|.
    ENDIF.

    r_response = |{ r_response }{ mc_newline }Label Short: { ls_data_element-scrtext_s }|.
    r_response = |{ r_response }{ mc_newline }Label Medium: { ls_data_element-scrtext_m }|.
    r_response = |{ r_response }{ mc_newline }Label Long: { ls_data_element-scrtext_l }|.
    r_response = |{ r_response }{ mc_newline }Label Heading: { ls_data_element-reptext }|.

    IF ls_data_element-refkind = mc_refkind_reference.

      r_response = |{ r_response }{ mc_newline }Type: { ls_data_element-datatype } (reference type)|.
      r_response = |{ r_response }{ mc_newline }Referenced Type: { ls_data_element-domname }|.

      IF ls_data_element-leng <> 0.
        r_response = |{ r_response }{ mc_newline }Length: { CONV i( ls_data_element-leng ) }|.
      ENDIF.

    ELSE.

      IF ls_data_element-domname IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline }Domain Name: { ls_data_element-domname }|.
      ENDIF.

      r_response = |{ r_response }{ mc_newline }Type: { ls_data_element-datatype }|.
      r_response = |{ r_response }{ mc_newline }Length: { CONV i( ls_data_element-leng ) }|.

      IF ls_data_element-datatype = 'DEC' OR ls_data_element-datatype = 'QUAN' OR ls_data_element-datatype = 'CURR' OR ls_data_element-decimals <> 0.
        r_response = |{ r_response }{ mc_newline }Decimals: { CONV i( ls_data_element-decimals ) }|.
      ENDIF.

    ENDIF.

    IF ls_data_element-shlpname IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Search Help: { ls_data_element-shlpname }, parameter { ls_data_element-shlpfield }|.
    ENDIF.

    IF ls_data_element-memoryid IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Parameter ID: { ls_data_element-memoryid }|.
    ENDIF.

    IF ls_data_element-deffdname IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Default Component Name: { ls_data_element-deffdname }|.
    ENDIF.

    IF ls_data_element-logflag IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Change Document: Yes|.
    ENDIF.

    IF me->is_active( l_data_element ) = abap_false.
      r_response = |{ r_response }{ mc_newline }WARNING: the data element has inactive changes, which are shown here.|.
    ENDIF.

  ENDMETHOD.

  METHOD search.

    DATA: l_data_element_name TYPE string,
          l_short_description TYPE string,
          l_description       TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT a~obj_name AS name, a~masterlang, b~as4local, b~domname, b~datatype, b~leng, b~decimals, b~refkind
      FROM tadir AS a INNER JOIN dd04l AS b
      ON b~rollname = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_data_elements).               "#EC CI_GENBUFF #EC CI_BUFFJOIN

    IF sy-subrc <> 0.
      r_response = |No data element found in package { l_package }.|.
      RETURN.
    ENDIF.

    "The active version comes first. Inactive versions are only used for data elements that were never activated
    SORT lt_data_elements BY name as4local.

    DELETE ADJACENT DUPLICATES FROM lt_data_elements COMPARING name.

    SELECT a~obj_name AS name, b~ddlanguage, b~as4local, b~ddtext
      FROM tadir AS a INNER JOIN dd04t AS b
      ON b~rollname = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF #EC CI_BUFFJOIN

    "The active texts come first
    SORT lt_texts BY name as4local ddlanguage.

    l_data_element_name = |*{ condense( i_data_element_name ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_data_elements ASSIGNING FIELD-SYMBOL(<ls_data_element>).

      IF i_data_element_name IS NOT INITIAL AND NOT <ls_data_element>-name CP l_data_element_name.
        CONTINUE.
      ENDIF.

      "Description in the original language or, if there is none, in any other language
      l_description = VALUE #( lt_texts[ name = <ls_data_element>-name
                                         ddlanguage = <ls_data_element>-masterlang ]-ddtext
                               DEFAULT VALUE #( lt_texts[ name = <ls_data_element>-name ]-ddtext OPTIONAL ) ).

      IF i_short_description IS NOT INITIAL AND NOT l_description CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline }{ mc_newline }|.
      ENDIF.

      r_response = |{ r_response }Data Element: { <ls_data_element>-name }{ mc_newline }|.
      r_response = |{ r_response }Description: { l_description }{ mc_newline }|.

      IF <ls_data_element>-refkind = mc_refkind_reference.

        r_response = |{ r_response }Type: { <ls_data_element>-datatype } (reference type){ mc_newline }|.
        r_response = |{ r_response }Referenced Type: { <ls_data_element>-domname }|.

      ELSE.

        IF <ls_data_element>-domname IS NOT INITIAL.
          r_response = |{ r_response }Domain: { <ls_data_element>-domname }{ mc_newline }|.
        ENDIF.

        r_response = |{ r_response }Type: { <ls_data_element>-datatype }{ mc_newline }|.
        r_response = |{ r_response }Length: { CONV i( <ls_data_element>-leng ) }|.

        IF <ls_data_element>-datatype = 'DEC' OR <ls_data_element>-datatype = 'QUAN' OR <ls_data_element>-datatype = 'CURR' OR <ls_data_element>-decimals <> 0.
          r_response = |{ r_response }{ mc_newline }Decimals: { CONV i( <ls_data_element>-decimals ) }|.
        ENDIF.

      ENDIF.

      IF <ls_data_element>-as4local <> 'A'.
        r_response = |{ r_response }{ mc_newline }WARNING: the data element is not active.|.
      ENDIF.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No data element matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD update.

    "This method is called by the chat, which always passes all parameters. Initial values cannot be
    "distinguished from missing ones, so they are kept unchanged.
    r_response = me->change( VALUE #( data_element_name = i_data_element_name
                                      transport_request = i_transport_request
                                      short_description = i_short_description
                                      domain_name       = i_domain_name
                                      data_type         = i_data_type
                                      length            = i_length
                                      decimals          = i_decimals
                                      label_short       = i_label_short
                                      label_medium      = i_label_medium
                                      label_long        = i_label_long
                                      label_heading     = i_label_heading
                                      change_length     = xsdbool( i_length IS NOT INITIAL )
                                      change_decimals   = xsdbool( i_decimals IS NOT INITIAL ) ) ).

  ENDMETHOD.

  METHOD change.

    DATA ls_data_element TYPE dd04v.

    DATA l_error TYPE string.

    DATA(l_data_element) = i_s_change-data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF me->exists( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } not found.|.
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
        AND obj_name = @l_data_element
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Data Element { l_data_element } was not updated. It is not assigned to a package.|.
      RETURN.
    ENDIF.

    IF ls_tadir-genflag IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not updated. Generated data elements are not supported. Update must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF ls_tadir-srcsystem = 'SAP'.
      r_response = |Data Element { l_data_element } was not updated. Changing it would be a modification of an SAP object.|.
      RETURN.
    ENDIF.

    IF me->is_locked( l_data_element ) = abap_true.
      r_response = |Data Element { l_data_element } is locked.|.
      RETURN.
    ENDIF.

    "State M returns the newest version. Inactive changes would be lost if the active version was used
    CALL FUNCTION 'DDIF_DTEL_GET'
      EXPORTING
        name          = l_data_element
        state         = 'M'
        langu         = ls_tadir-masterlang
      IMPORTING
        dd04v_wa      = ls_data_element
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_data_element IS INITIAL.
      r_response = |Error while reading data element { l_data_element }.|.
      RETURN.
    ENDIF.

    DATA(l_old_domain) = ls_data_element-domname.

    "The domain determines the type. The data type is only used if no domain was passed
    IF i_s_change-domain_name IS NOT INITIAL.

      me->_set_domain(
        EXPORTING
          i_domain_name     = i_s_change-domain_name
        IMPORTING
          e_error           = l_error
        CHANGING
          ch_s_data_element = ls_data_element
      ).

    ELSEIF i_s_change-data_type IS NOT INITIAL OR
           i_s_change-change_length = abap_true OR
           i_s_change-change_decimals = abap_true.

      me->_set_built_in_type(
        EXPORTING
          i_data_type       = i_s_change-data_type
          i_length          = i_s_change-length
          i_decimals        = i_s_change-decimals
          i_change_length   = i_s_change-change_length
          i_change_decimals = i_s_change-change_decimals
        IMPORTING
          e_error           = l_error
        CHANGING
          ch_s_data_element = ls_data_element
      ).

    ENDIF.

    IF l_error IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    IF i_s_change-short_description IS NOT INITIAL.
      ls_data_element-ddtext = i_s_change-short_description.
    ENDIF.

    "The maximum length of a label is extended if the new label does not fit
    IF i_s_change-label_short IS NOT INITIAL.
      ls_data_element-scrtext_s = i_s_change-label_short.
      ls_data_element-scrlen1 = nmax( val1 = CONV i( ls_data_element-scrlen1 ) val2 = strlen( i_s_change-label_short ) ).
    ENDIF.

    IF i_s_change-label_medium IS NOT INITIAL.
      ls_data_element-scrtext_m = i_s_change-label_medium.
      ls_data_element-scrlen2 = nmax( val1 = CONV i( ls_data_element-scrlen2 ) val2 = strlen( i_s_change-label_medium ) ).
    ENDIF.

    IF i_s_change-label_long IS NOT INITIAL.
      ls_data_element-scrtext_l = i_s_change-label_long.
      ls_data_element-scrlen3 = nmax( val1 = CONV i( ls_data_element-scrlen3 ) val2 = strlen( i_s_change-label_long ) ).
    ENDIF.

    IF i_s_change-label_heading IS NOT INITIAL.
      ls_data_element-reptext = i_s_change-label_heading.
      ls_data_element-headlen = nmax( val1 = CONV i( ls_data_element-headlen ) val2 = strlen( i_s_change-label_heading ) ).
    ENDIF.

    ls_data_element-rollname = l_data_element.
    ls_data_element-ddlanguage = ls_tadir-masterlang.
    ls_data_element-as4user = sy-uname.
    ls_data_element-as4date = sy-datum.
    ls_data_element-as4time = sy-uzeit.

    "The data element is only changed if the change can be recorded
    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_data_element )
        i_object_class = 'DICT'
        i_package = ls_tadir-devclass
        i_language = ls_tadir-masterlang
      IMPORTING
        e_transport_request = DATA(l_recorded_in)
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_false.
      r_response = |Data Element { l_data_element } was not updated. It was not possible to add it to the transport request { l_transport_request }. { me->_get_system_message( ) }|.
      RETURN.
    ENDIF.

    me->_put(
      EXPORTING
        i_s_data_element = ls_data_element
      IMPORTING
        e_error          = l_error
    ).

    IF l_error IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    me->_activate(
      EXPORTING
        i_data_element_name = l_data_element
      IMPORTING
        e_active            = DATA(l_active)
        e_messages          = DATA(l_messages)
    ).

    COMMIT WORK.

    IF l_active = abap_true.
      r_response = |Data Element { l_data_element } updated successfully.|.
    ELSE.
      r_response = |Data Element { l_data_element } updated but not activated. The changes are saved as inactive.|.
    ENDIF.

    IF l_old_domain IS NOT INITIAL AND ls_data_element-domname IS INITIAL.
      r_response = |{ r_response }{ mc_newline }The domain { l_old_domain } was replaced by the built-in type { ls_data_element-datatype }.|.
    ENDIF.

    IF l_recorded_in IS NOT INITIAL AND l_recorded_in <> l_transport_request.
      r_response = |{ r_response }{ mc_newline }The change was recorded in the transport request { l_recorded_in }, where the data element is locked.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD delete.

    DATA lt_objects_with_references TYPE STANDARD TABLE OF dcobjbez.

    DATA l_deleted TYPE abap_bool.

    CLEAR r_response.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF me->exists( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } not found.|.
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
        AND obj_name = @l_data_element
        AND delflag = @space
      INTO @DATA(ls_tadir).

    CALL FUNCTION 'DDIF_OBJECT_DELETE'
      EXPORTING
        type                    = mc_object
        name                    = l_data_element
      IMPORTING
        deleted                 = l_deleted
      TABLES
        objects_with_references = lt_objects_with_references
      EXCEPTIONS
        illegal_input           = 1
        no_authority            = 2
        OTHERS                  = 3.

    IF sy-subrc <> 0 OR l_deleted IS INITIAL.

      r_response = |Data Element { l_data_element } was not deleted.|.

      LOOP AT lt_objects_with_references ASSIGNING FIELD-SYMBOL(<ls_objects_with_references>).

        IF sy-tabix = 1.
          r_response = |{ r_response }{ mc_newline }The data element { l_data_element } is still being referenced by the following object(s):|.
        ENDIF.

        r_response = |{ r_response }{ mc_newline } - Object Name: { <ls_objects_with_references>-name } Type: { <ls_objects_with_references>-type } |.

      ENDLOOP.

      RETURN.
    ENDIF.

    lo_cts_api->insert_object(
      EXPORTING
        i_s_object = VALUE #( trkorr = l_transport_request
                              object = mc_object
                              obj_name = l_data_element )
        i_object_class = 'DICT'
        i_package = ls_tadir-devclass
        i_language = sy-langu
      IMPORTING
        e_inserted = DATA(l_inserted)
    ).

    IF l_inserted = abap_true.
      r_response = |Data Element { l_data_element } was deleted successfully.|.
    ELSE.
      r_response = |Data Element { l_data_element } was deleted but it was not possible to add it to the transport request { l_transport_request }.|.
    ENDIF.

  ENDMETHOD.

  METHOD activate.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF me->exists( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } not found.|.
      RETURN.
    ENDIF.

    IF me->is_active( l_data_element ) = abap_true.
      r_response = |Data Element { l_data_element } is already active.|.
      RETURN.
    ENDIF.

    me->_activate(
      EXPORTING
        i_data_element_name = l_data_element
      IMPORTING
        e_active            = DATA(l_active)
        e_messages          = DATA(l_messages)
    ).

    COMMIT WORK.

    IF l_active = abap_true.
      r_response = |Data Element { l_data_element } activated successfully.|.
    ELSE.
      r_response = |Data Element { l_data_element } was not activated.|.
    ENDIF.

    IF l_messages IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }{ l_messages }|.
    ENDIF.

  ENDMETHOD.

  METHOD get_translation.

    CLEAR r_response.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    IF me->exists( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } not found.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    SELECT SINGLE sptxt
      FROM t002t
      WHERE spras = @sy-langu
        AND sprsl = @l_language
      INTO @DATA(l_language_description).

    "Inactive texts come first (N - new, A - active). Usually, they only exist in the original language
    SELECT as4local, ddtext, reptext, scrtext_s, scrtext_m, scrtext_l
      FROM dd04t
      WHERE rollname = @l_data_element
        AND ddlanguage = @l_language
      ORDER BY as4local DESCENDING
      INTO TABLE @DATA(lt_texts).

    IF sy-subrc <> 0.
      r_response = |Data Element { l_data_element } is not translated into { l_language_description }.|.
      RETURN.
    ENDIF.

    DATA(ls_text) = lt_texts[ 1 ].

    r_response = |Data Element: { l_data_element }|.
    r_response = |{ r_response }{ mc_newline }Language: { l_language_description }|.
    r_response = |{ r_response }{ mc_newline }Short Description: { COND string( WHEN ls_text-ddtext IS INITIAL THEN `(not translated)` ELSE ls_text-ddtext ) }|.
    r_response = |{ r_response }{ mc_newline }Label Short: { COND string( WHEN ls_text-scrtext_s IS INITIAL THEN `(not translated)` ELSE ls_text-scrtext_s ) }|.
    r_response = |{ r_response }{ mc_newline }Label Medium: { COND string( WHEN ls_text-scrtext_m IS INITIAL THEN `(not translated)` ELSE ls_text-scrtext_m ) }|.
    r_response = |{ r_response }{ mc_newline }Label Long: { COND string( WHEN ls_text-scrtext_l IS INITIAL THEN `(not translated)` ELSE ls_text-scrtext_l ) }|.
    r_response = |{ r_response }{ mc_newline }Label Heading: { COND string( WHEN ls_text-reptext IS INITIAL THEN `(not translated)` ELSE ls_text-reptext ) }|.

  ENDMETHOD.

  METHOD set_translation.

    DATA: lt_pcx_s1 TYPE STANDARD TABLE OF lxe_pcx_s1,
          lt_e071   TYPE trwbo_t_e071.

    DATA: l_custmnr TYPE lxecustmnr VALUE '999999',
          l_objtype TYPE trobjtype VALUE mc_object,
          l_objname TYPE lxeobjname,
          l_status  TYPE lxestatprc,
          l_error   TYPE lxestring,
          l_invalid TYPE string.

    CLEAR r_response.

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    l_objname = l_data_element.

    SELECT SINGLE pgmid, object, obj_name, devclass, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_data_element
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      r_response = |Data Element { l_data_element } not found.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    IF l_language = ls_tadir-masterlang.
      r_response = |Data Element { l_data_element } was not translated. The target language is the original language of the data element. Update the data element instead.|.
      RETURN.
    ENDIF.

    IF i_short_description IS INITIAL AND i_label_short IS INITIAL AND i_label_medium IS INITIAL AND
       i_label_long IS INITIAL AND i_label_heading IS INITIAL.
      r_response = |Data Element { l_data_element } was not translated. There are no texts to translate.|.
      RETURN.
    ENDIF.

    IF me->is_active( l_data_element ) = abap_false.
      r_response = |Data Element { l_data_element } was not translated. It has inactive changes. Activate it first.|.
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
      r_response = |Data Element { l_data_element } was not translated. The language is not supported by the SAP translation tools.|.
      RETURN.
    ENDIF.

    "The translated labels must respect the maximum lengths defined in the data element
    SELECT SINGLE headlen, scrlen1, scrlen2, scrlen3
      FROM dd04l
      WHERE rollname = @l_data_element
        AND as4local = 'A'
      INTO @DATA(ls_lengths).

    IF strlen( i_label_short ) > ls_lengths-scrlen1.
      l_invalid = |{ l_invalid }{ mc_newline } - Label Short: { CONV i( ls_lengths-scrlen1 ) }|.
    ENDIF.

    IF strlen( i_label_medium ) > ls_lengths-scrlen2.
      l_invalid = |{ l_invalid }{ mc_newline } - Label Medium: { CONV i( ls_lengths-scrlen2 ) }|.
    ENDIF.

    IF strlen( i_label_long ) > ls_lengths-scrlen3.
      l_invalid = |{ l_invalid }{ mc_newline } - Label Long: { CONV i( ls_lengths-scrlen3 ) }|.
    ENDIF.

    IF strlen( i_label_heading ) > ls_lengths-headlen.
      l_invalid = |{ l_invalid }{ mc_newline } - Label Heading: { CONV i( ls_lengths-headlen ) }|.
    ENDIF.

    IF l_invalid IS NOT INITIAL.
      r_response = |Data Element { l_data_element } was not translated. These labels exceed the maximum length defined in the data element:{ l_invalid }|.
      RETURN.
    ENDIF.

    "All texts are replaced when writing, so the existing translations must be passed as well
    SELECT SINGLE ddtext, reptext, scrtext_s, scrtext_m, scrtext_l
      FROM dd04t
      WHERE rollname = @l_data_element
        AND ddlanguage = @l_language
        AND as4local = 'A'
      INTO @DATA(ls_text).

    IF i_short_description IS NOT INITIAL.
      ls_text-ddtext = i_short_description.
    ENDIF.

    IF i_label_short IS NOT INITIAL.
      ls_text-scrtext_s = i_label_short.
    ENDIF.

    IF i_label_medium IS NOT INITIAL.
      ls_text-scrtext_m = i_label_medium.
    ENDIF.

    IF i_label_long IS NOT INITIAL.
      ls_text-scrtext_l = i_label_long.
    ENDIF.

    IF i_label_heading IS NOT INITIAL.
      ls_text-reptext = i_label_heading.
    ENDIF.

    lt_pcx_s1 = VALUE #( ( textkey = 'DDTEXT' t_text = ls_text-ddtext )
                         ( textkey = 'SCRTEXT_S' t_text = ls_text-scrtext_s )
                         ( textkey = 'SCRTEXT_M' t_text = ls_text-scrtext_m )
                         ( textkey = 'SCRTEXT_L' t_text = ls_text-scrtext_l )
                         ( textkey = 'REPTEXT' t_text = ls_text-reptext ) ).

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
      r_response = |Error updating translations. Data Element: { l_data_element }. Target language: { ls_target_language-langshort }. { l_error }|.
      RETURN.
    ENDIF.

    lt_e071 = VALUE #( ( trkorr = l_transport_request
                         pgmid = 'LANG'
                         object = 'DTED'
                         obj_name = l_data_element
                         lang = l_language ) ).

    DATA(l_success) = lo_cts_api->add_object(
      EXPORTING
        i_transport_request = l_transport_request
      CHANGING
        ch_t_e071           = lt_e071
    ).

    IF l_success = abap_true.
      r_response = |Translations updated successfully. Data Element: { l_data_element }. Target language: { ls_target_language-langshort }.|.
    ELSE.
      r_response = |Translations updated successfully but they were not added to the transport request { l_transport_request }. Data Element: { l_data_element }. Target language: { ls_target_language-langshort }.|.
    ENDIF.

  ENDMETHOD.

  METHOD exists.

    SELECT SINGLE @abap_true
      FROM dd04l
      INTO @r_exists
      WHERE rollname = @i_data_element_name.

  ENDMETHOD.

  METHOD is_active.

    SELECT as4local
      FROM dd04l
      WHERE rollname = @i_data_element_name
      INTO TABLE @DATA(lt_states).

    r_active = xsdbool( line_exists( lt_states[ as4local = 'A' ] ) AND
                        NOT line_exists( lt_states[ as4local = 'N' ] ) AND
                        NOT line_exists( lt_states[ as4local = 'L' ] ) ).

  ENDMETHOD.

  METHOD is_locked.

    DATA: lt_lock_entries TYPE STANDARD TABLE OF seqg3.

    DATA: l_argument TYPE seqg3-garg.

    r_locked = abap_false.

    l_argument = |{ mc_object }{ i_data_element_name }|.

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

    DATA(l_data_element) = i_data_element_name.

    l_data_element = condense( to_upper( l_data_element ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_data_element
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    r_response = l_transport_request.

  ENDMETHOD.

  METHOD _set_domain.

    CLEAR e_error.

    DATA(l_domain_name) = i_domain_name.

    l_domain_name = condense( to_upper( l_domain_name ) ).

    IF ch_s_data_element-refkind = mc_refkind_reference.
      e_error = |The type of data elements with a reference type cannot be changed. It must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF ch_s_data_element-domname = l_domain_name.
      RETURN.
    ENDIF.

    SELECT SINGLE datatype, leng, decimals
      FROM dd01l
      WHERE domname = @l_domain_name
        AND as4local = 'A'
      INTO @DATA(ls_domain).

    IF sy-subrc <> 0.
      e_error = |The domain { l_domain_name } does not exist or is not active.|.
      RETURN.
    ENDIF.

    ch_s_data_element-domname = l_domain_name.
    ch_s_data_element-refkind = mc_refkind_domain.
    ch_s_data_element-datatype = ls_domain-datatype.
    ch_s_data_element-leng = ls_domain-leng.
    ch_s_data_element-decimals = ls_domain-decimals.

    "Calculated by SAP
    CLEAR ch_s_data_element-outputlen.

  ENDMETHOD.

  METHOD _set_built_in_type.

    DATA: l_data_type TYPE dd04v-datatype,
          l_length    TYPE i,
          l_decimals  TYPE i.

    CLEAR e_error.

    l_data_type = ch_s_data_element-datatype.

    IF i_data_type IS NOT INITIAL.

      NEW ycl_aai_fc_ddic_tools_util( )->determine_data_type(
        EXPORTING
          i_data_type = i_data_type
        IMPORTING
          e_data_type = l_data_type
          e_error     = e_error
      ).

      IF l_data_type IS INITIAL.
        RETURN.
      ENDIF.

    ENDIF.

    IF i_length < 0 OR i_decimals < 0.
      e_error = |Length and decimals cannot be negative.|.
      RETURN.
    ENDIF.

    "The length and the decimals of the old type do not apply to another type
    IF l_data_type = ch_s_data_element-datatype.
      l_length = ch_s_data_element-leng.
      l_decimals = ch_s_data_element-decimals.
    ENDIF.

    IF i_change_length = abap_true.
      l_length = i_length.
    ENDIF.

    IF i_change_decimals = abap_true.
      l_decimals = i_decimals.
    ENDIF.

    "Nothing to change. A domain with the same type is kept
    IF l_data_type = ch_s_data_element-datatype AND
       l_length = ch_s_data_element-leng AND
       l_decimals = ch_s_data_element-decimals.
      RETURN.
    ENDIF.

    IF ch_s_data_element-refkind = mc_refkind_reference.
      e_error = |The type of data elements with a reference type cannot be changed. It must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF ch_s_data_element-domname IS NOT INITIAL AND i_data_type IS INITIAL.
      e_error = |Length and decimals are defined by the domain { ch_s_data_element-domname }. Change the domain or, to replace it by a built-in type, send the data type as well.|.
      RETURN.
    ENDIF.

    IF l_length = 0 AND ( l_data_type = 'CHAR' OR l_data_type = 'NUMC' OR l_data_type = 'RAW'  OR l_data_type = 'SSTR' OR
                          l_data_type = 'DEC'  OR l_data_type = 'QUAN' OR l_data_type = 'CURR' ).
      e_error = |The data type { l_data_type } requires a length.|.
      RETURN.
    ENDIF.

    ch_s_data_element-datatype = l_data_type.
    ch_s_data_element-leng = l_length.
    ch_s_data_element-decimals = l_decimals.

    "The output length is calculated by SAP
    CLEAR: ch_s_data_element-domname,
           ch_s_data_element-refkind,
           ch_s_data_element-outputlen.

  ENDMETHOD.

  METHOD _put.

    CLEAR e_error.

    CALL FUNCTION 'DDIF_DTEL_PUT'
      EXPORTING
        name              = i_s_data_element-rollname
        dd04v_wa          = i_s_data_element
      EXCEPTIONS
        dtel_not_found    = 1
        name_inconsistent = 2
        dtel_inconsistent = 3
        put_failure       = 4
        put_refused       = 5
        OTHERS            = 6.

    CASE sy-subrc.
      WHEN 0.
        RETURN.
      WHEN 1.
        e_error = |The data element was not found.|.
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

    CALL FUNCTION 'DDIF_DTEL_ACTIVATE'
      EXPORTING
        name        = i_data_element_name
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

    e_messages = me->_get_activation_log( i_data_element_name ).

  ENDMETHOD.

  METHOD _get_activation_log.

    DATA lt_lines TYPE STANDARD TABLE OF trlog.

    DATA l_log_name TYPE ddprh-protname.

    CLEAR r_messages.

    l_log_name = |ACT{ mc_object }{ replace( val = i_data_element_name sub = '/' with = '-' occ = 0 ) }|.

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

