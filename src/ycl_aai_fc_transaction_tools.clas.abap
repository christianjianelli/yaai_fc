CLASS ycl_aai_fc_transaction_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid  VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'TRAN'.

    METHODS create_report_transaction
      IMPORTING
                i_transaction_code  TYPE tcode
                i_short_description TYPE ttext_stct
                i_program           TYPE programm
                i_package           TYPE packname
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS create_dialog_transaction
      IMPORTING
                i_transaction_code  TYPE tcode
                i_short_description TYPE ttext_stct
                i_program           TYPE programm
                i_screen_number     TYPE scradnum
                i_package           TYPE packname
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_transaction_code TYPE tcode
      RETURNING VALUE(r_response)  TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_transaction_code  TYPE tcode OPTIONAL
                i_short_description TYPE ttext_stct OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS delete
      IMPORTING
                i_transaction_code  TYPE tcode
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS set_translation
      IMPORTING
                i_transaction_code  TYPE tcode
                i_short_description TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
                i_language          TYPE spras
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_translation
      IMPORTING
                i_transaction_code TYPE tcode
                i_language         TYPE spras
      RETURNING VALUE(r_response)  TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_newline         TYPE c LENGTH 1 VALUE cl_abap_char_utilities=>newline,
               mc_max_length_text TYPE i VALUE 36,
               mc_executable      TYPE trdir-subc VALUE '1',
               mc_oo_framework    TYPE string VALUE `OS_APPLICATION`.

    "Bits of the field TSTC-CINFO (see include LSEUKTOP)
    CONSTANTS: mc_hex_menu      TYPE x LENGTH 1 VALUE '01',
               mc_hex_parameter TYPE x LENGTH 1 VALUE '02',
               mc_hex_object    TYPE x LENGTH 1 VALUE '08',
               mc_hex_variant   TYPE x LENGTH 1 VALUE '10',
               mc_hex_report    TYPE x LENGTH 1 VALUE '80'.

    TYPES: BEGIN OF ty_transaction_s,
             code     TYPE tstc-tcode,
             program  TYPE tstc-pgmna,
             screen   TYPE tstc-dypno,
             cinfo    TYPE tstc-cinfo,
             param    TYPE tstcp-param,
             in_tadir TYPE abap_bool,
             package  TYPE tadir-devclass,
             language TYPE tadir-masterlang,
             system   TYPE tadir-srcsystem,
             genflag  TYPE tadir-genflag,
           END OF ty_transaction_s.

    METHODS _create
      IMPORTING
                i_transaction_code  TYPE tcode
                i_short_description TYPE ttext_stct
                i_transaction_type  TYPE rglif-docutype
                i_program           TYPE programm
                i_screen_number     TYPE scradnum OPTIONAL
                i_package           TYPE packname
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS _get_transaction
      IMPORTING
        i_transaction_code TYPE tcode
      EXPORTING
        e_s_transaction    TYPE ty_transaction_s
        e_error            TYPE string.

    METHODS _exists
      IMPORTING
                i_transaction_code TYPE tcode
      RETURNING VALUE(r_exists)    TYPE abap_bool.

    "Checks if the transaction can be changed. Objects outside the customer namespaces are never changed
    METHODS _check_change
      IMPORTING
        i_transaction_code  TYPE tcode
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_s_transaction     TYPE ty_transaction_s
        e_transport_request TYPE trkorr
        e_error             TYPE string.

    METHODS _is_customer_object
      IMPORTING
                i_transaction_code TYPE tcode
      RETURNING VALUE(r_result)    TYPE abap_bool.

    "Describes the type of the transaction and what it starts, one line for each value
    METHODS _describe
      IMPORTING
                i_s_transaction      TYPE ty_transaction_s
      RETURNING VALUE(r_description) TYPE string.

    "Checks if a change can be recorded in a transport request. Nothing is recorded
    METHODS _check_recording
      IMPORTING
                i_transaction_code TYPE tcode
                i_package          TYPE csequence
      RETURNING VALUE(r_error)     TYPE string.

    METHODS _record_translation
      IMPORTING
                i_s_transaction     TYPE ty_transaction_s
                i_language          TYPE spras
                i_transport_request TYPE trkorr
      RETURNING VALUE(r_error)      TYPE string.

    "If the object is locked in another request, SAP records the change there
    METHODS _get_lock_note
      IMPORTING
                i_transaction_code  TYPE tcode
                i_transport_request TYPE trkorr
      RETURNING VALUE(r_note)       TYPE string.

    METHODS _unlock
      IMPORTING
        i_transaction_code TYPE tcode.

    METHODS _get_message
      RETURNING VALUE(r_message) TYPE string.

    METHODS _determine_language
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_language) TYPE spras.

    METHODS _get_iso_code
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_iso_code) TYPE string.

ENDCLASS.



CLASS ycl_aai_fc_transaction_tools IMPLEMENTATION.

  METHOD create_report_transaction.

    r_response = me->_create(
      EXPORTING
        i_transaction_code  = i_transaction_code
        i_short_description = i_short_description
        i_transaction_type  = ststc_c_type_report
        i_program           = i_program
        i_package           = i_package
        i_transport_request = i_transport_request
    ).

  ENDMETHOD.

  METHOD create_dialog_transaction.

    r_response = me->_create(
      EXPORTING
        i_transaction_code  = i_transaction_code
        i_short_description = i_short_description
        i_transaction_type  = ststc_c_type_dialog
        i_program           = i_program
        i_screen_number     = i_screen_number
        i_package           = i_package
        i_transport_request = i_transport_request
    ).

  ENDMETHOD.

  METHOD read.

    DATA lt_iso_codes TYPE string_table.

    CLEAR r_response.

    me->_get_transaction(
      EXPORTING
        i_transaction_code = i_transaction_code
      IMPORTING
        e_s_transaction    = DATA(ls_transaction)
        e_error            = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    SELECT sprsl, ttext
      FROM tstct
      WHERE tcode = @ls_transaction-code
      ORDER BY sprsl
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF

    LOOP AT lt_texts ASSIGNING FIELD-SYMBOL(<ls_text>).
      APPEND me->_get_iso_code( <ls_text>-sprsl ) TO lt_iso_codes.
    ENDLOOP.

    "Description in the logon language or, if there is none, in the original language or in any other one
    DATA(l_description) = VALUE #( lt_texts[ sprsl = sy-langu ]-ttext
                                   DEFAULT VALUE #( lt_texts[ sprsl = ls_transaction-language ]-ttext
                                   DEFAULT VALUE #( lt_texts[ 1 ]-ttext OPTIONAL ) ) ).

    r_response = |Transaction: { ls_transaction-code }|
              && |{ mc_newline }Description: { l_description }|
              && |{ me->_describe( ls_transaction ) }|.

    IF ls_transaction-in_tadir = abap_true.
      r_response = |{ r_response }{ mc_newline }Package: { ls_transaction-package }|
                && |{ mc_newline }Original language: { me->_get_iso_code( ls_transaction-language ) }|.
    ENDIF.

    r_response = |{ r_response }{ mc_newline }Available languages: { concat_lines_of( table = lt_iso_codes sep = `, ` ) }|.

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = ls_transaction-code
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_current_transport_request)
    ).

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Transport request: { l_current_transport_request }|.
    ENDIF.

  ENDMETHOD.

  METHOD search.

    DATA: l_transaction_code  TYPE string,
          l_short_description TYPE string,
          l_description       TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT a~obj_name AS name, a~masterlang, b~pgmna, b~dypno, b~cinfo
      FROM tadir AS a INNER JOIN tstc AS b
      ON b~tcode = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_transactions).                "#EC CI_GENBUFF #EC CI_BUFFJOIN

    IF sy-subrc <> 0.
      r_response = |No transaction found in package { l_package }.|.
      RETURN.
    ENDIF.

    SORT lt_transactions BY name.

    SELECT a~obj_name AS name, b~sprsl, b~ttext
      FROM tadir AS a INNER JOIN tstct AS b
      ON b~tcode = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF #EC CI_BUFFJOIN

    SORT lt_texts BY name sprsl.

    SELECT a~obj_name AS name, b~param
      FROM tadir AS a INNER JOIN tstcp AS b
      ON b~tcode = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_parameters).                  "#EC CI_GENBUFF #EC CI_BUFFJOIN

    SORT lt_parameters BY name.

    l_transaction_code = |*{ condense( i_transaction_code ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_transactions ASSIGNING FIELD-SYMBOL(<ls_transaction>).

      IF i_transaction_code IS NOT INITIAL AND NOT <ls_transaction>-name CP l_transaction_code.
        CONTINUE.
      ENDIF.

      "Description in the original language or, if there is none, in any other language
      l_description = VALUE #( lt_texts[ name = <ls_transaction>-name
                                         sprsl = <ls_transaction>-masterlang ]-ttext
                               DEFAULT VALUE #( lt_texts[ name = <ls_transaction>-name ]-ttext OPTIONAL ) ).

      IF i_short_description IS NOT INITIAL AND NOT l_description CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline }{ mc_newline }|.
      ENDIF.

      DATA(ls_transaction) = VALUE ty_transaction_s( code    = <ls_transaction>-name
                                                     program = <ls_transaction>-pgmna
                                                     screen  = <ls_transaction>-dypno
                                                     cinfo   = <ls_transaction>-cinfo
                                                     param   = VALUE #( lt_parameters[ name = <ls_transaction>-name ]-param OPTIONAL ) ).

      r_response = |{ r_response }Transaction: { <ls_transaction>-name }|
                && |{ mc_newline }Description: { l_description }|
                && |{ me->_describe( ls_transaction ) }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No transaction matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD delete.

    CLEAR r_response.

    me->_check_change(
      EXPORTING
        i_transaction_code  = i_transaction_code
        i_transport_request = i_transport_request
      IMPORTING
        e_s_transaction     = DATA(ls_transaction)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_error) = me->_check_recording( i_transaction_code = ls_transaction-code
                                          i_package          = ls_transaction-package ).

    IF l_error IS NOT INITIAL.
      r_response = |Transaction { ls_transaction-code } was not deleted. { l_error }|.
      RETURN.
    ENDIF.

    "Locks and missing authorizations are reported with an error message instead of an exception
    CALL FUNCTION 'RPY_TRANSACTION_DELETE'
      EXPORTING
        transaction      = ls_transaction-code
        transport_number = l_transport_request
      EXCEPTIONS
        not_excecuted    = 1
        object_not_found = 2
        error_message    = 3
        OTHERS           = 4.

    IF sy-subrc <> 0.
      r_response = |Transaction { ls_transaction-code } was not deleted. { me->_get_message( ) }|.
      RETURN.
    ENDIF.

    "The function module also ends without exception if the deletion was cancelled
    IF me->_exists( ls_transaction-code ) = abap_true.
      r_response = |Transaction { ls_transaction-code } was not deleted. The deletion was cancelled by SAP.|.
      RETURN.
    ENDIF.

    r_response = |Transaction { ls_transaction-code } deleted successfully.|
              && |{ me->_get_lock_note( i_transaction_code  = ls_transaction-code
                                        i_transport_request = l_transport_request ) }|.

  ENDMETHOD.

  METHOD get_translation.

    CLEAR r_response.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    me->_get_transaction(
      EXPORTING
        i_transaction_code = i_transaction_code
      IMPORTING
        e_s_transaction    = DATA(ls_transaction)
        e_error            = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    SELECT SINGLE ttext
      FROM tstct
      WHERE sprsl = @l_language
        AND tcode = @ls_transaction-code
      INTO @DATA(l_text).

    IF sy-subrc <> 0.
      r_response = |No translation found for transaction { ls_transaction-code } in language { me->_get_iso_code( l_language ) }.|.
      RETURN.
    ENDIF.

    r_response = |Transaction: { ls_transaction-code }|
              && |{ mc_newline }Description: { l_text }|
              && |{ mc_newline }Language: { me->_get_iso_code( l_language ) }|.

  ENDMETHOD.

  METHOD set_translation.

    DATA lt_pcx_s1 TYPE STANDARD TABLE OF lxe_pcx_s1.

    DATA: l_custmnr TYPE lxecustmnr VALUE '999999',
          l_objtype TYPE trobjtype VALUE mc_object,
          l_objname TYPE lxeobjname,
          l_status  TYPE lxestatprc,
          l_error   TYPE lxestring.

    CLEAR r_response.

    "SAP deletes the translation if the text is empty
    IF i_short_description IS INITIAL.
      r_response = |The transaction was not translated. The description is missing.|.
      RETURN.
    ENDIF.

    IF strlen( i_short_description ) > mc_max_length_text.
      r_response = |The transaction was not translated. The description is too long ({ strlen( i_short_description ) } characters). Maximum: { mc_max_length_text } characters.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_transaction_code  = i_transaction_code
        i_transport_request = i_transport_request
      IMPORTING
        e_s_transaction     = DATA(ls_transaction)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF l_language = ls_transaction-language.
      r_response = |Transaction { ls_transaction-code } was not translated. { me->_get_iso_code( l_language ) } is its original language. The original description must be changed manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    SELECT language
      FROM lxe_t002x
      WHERE r3_lang = @ls_transaction-language
      AND is_r3_lang = 'X'
      AND langshort <> ''
      INTO @DATA(l_source_language)
      UP TO 1 ROWS.
    ENDSELECT.

    SELECT language
      FROM lxe_t002x
      WHERE r3_lang = @l_language
      AND is_r3_lang = 'X'
      AND langshort <> ''
      INTO @DATA(l_target_language)
      UP TO 1 ROWS.
    ENDSELECT.

    IF l_source_language IS INITIAL OR l_target_language IS INITIAL.
      r_response = |Transaction { ls_transaction-code } was not translated. The language is not supported by the SAP translation tools.|.
      RETURN.
    ENDIF.

    "The translation tools neither check the authorization (S_DEVELOP) nor lock the transaction
    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                           = 'MODIFY'
        object                         = ls_transaction-code
        object_class                   = mc_object
        suppress_corr_check            = abap_true
        suppress_corr_check_altogether = abap_true
        suppress_language_check        = abap_true
      EXCEPTIONS
        error_message                  = 1
        OTHERS                         = 2.

    IF sy-subrc <> 0.
      r_response = |Transaction { ls_transaction-code } was not translated. { me->_get_message( ) }|.
      RETURN.
    ENDIF.

    l_objname = ls_transaction-code.

    CALL FUNCTION 'LXE_OBJ_TEXT_PAIR_READ'
      EXPORTING
        t_lang    = l_target_language
        s_lang    = l_source_language
        custmnr   = l_custmnr
        objtype   = l_objtype
        objname   = l_objname
      IMPORTING
        err_msg   = l_error
      TABLES
        lt_pcx_s1 = lt_pcx_s1.

    IF lt_pcx_s1 IS INITIAL.
      me->_unlock( ls_transaction-code ).
      r_response = |Transaction { ls_transaction-code } was not translated. The original description could not be read by the SAP translation tools. { l_error }|.
      RETURN.
    ENDIF.

    LOOP AT lt_pcx_s1 ASSIGNING FIELD-SYMBOL(<ls_pcx_s1>).
      <ls_pcx_s1>-t_text = i_short_description.
    ENDLOOP.

    "The translation is only written if it can be transported
    DATA(l_recording_error) = me->_record_translation( i_s_transaction     = ls_transaction
                                                       i_language          = l_language
                                                       i_transport_request = l_transport_request ).

    IF l_recording_error IS NOT INITIAL.
      me->_unlock( ls_transaction-code ).
      r_response = |Transaction { ls_transaction-code } was not translated. { l_recording_error }|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'LXE_OBJ_TEXT_PAIR_WRITE'
      EXPORTING
        s_lang    = l_source_language
        t_lang    = l_target_language
        custmnr   = l_custmnr
        objtype   = l_objtype
        objname   = l_objname
      IMPORTING
        pstatus   = l_status
        err_msg   = l_error
      TABLES
        lt_pcx_s1 = lt_pcx_s1.

    me->_unlock( ls_transaction-code ).

    IF l_status <> 'S'.
      r_response = |Error updating translations. Transaction: { ls_transaction-code }. Target language: { me->_get_iso_code( l_language ) }. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Translations updated successfully. Transaction: { ls_transaction-code }. Target language: { me->_get_iso_code( l_language ) }.|.

  ENDMETHOD.

  METHOD _create.

    CLEAR r_response.

    DATA(l_transaction) = i_transaction_code.

    l_transaction = condense( to_upper( l_transaction ) ).

    IF l_transaction IS INITIAL.
      r_response = |The transaction was not created. The transaction code is missing.|.
      RETURN.
    ENDIF.

    "Objects outside the customer namespaces are never created
    IF me->_is_customer_object( l_transaction ) = abap_false.
      r_response = |Transaction { l_transaction } was not created. Only transactions in the customer namespaces Z* and Y* are supported.|.
      RETURN.
    ENDIF.

    IF NOT matches( val = l_transaction regex = '[A-Z0-9_-]+' ).
      r_response = |Transaction { l_transaction } was not created. The name is invalid. Only letters, digits, underscores and hyphens are allowed.|.
      RETURN.
    ENDIF.

    IF me->_exists( l_transaction ) = abap_true.
      r_response = |Transaction { l_transaction } was not created. It already exists.|.
      RETURN.
    ENDIF.

    IF i_short_description IS INITIAL.
      r_response = |Transaction { l_transaction } was not created. The description is missing.|.
      RETURN.
    ENDIF.

    DATA(l_program) = i_program.

    l_program = condense( to_upper( l_program ) ).

    "SAP does not check the program. The existence of the screen is not checked here either
    SELECT SINGLE subc
      FROM trdir
      WHERE name = @l_program
      INTO @DATA(l_program_type).

    IF sy-subrc <> 0.
      r_response = |Transaction { l_transaction } was not created. The program { l_program } does not exist or was never activated.|.
      RETURN.
    ENDIF.

    IF i_transaction_type = ststc_c_type_report AND l_program_type <> mc_executable.
      r_response = |Transaction { l_transaction } was not created. { l_program } is not an executable program (report). To start a screen of a program, create a dialog transaction.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = CONV trkorr( condense( to_upper( i_transport_request ) ) ).

    IF NEW ycl_aai_fc_cts_api( )->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    "For unknown packages, SAP opens a popup, which causes a runtime error in HTTP requests
    SELECT SINGLE @abap_true
      FROM tdevc
      WHERE devclass = @l_package
      INTO @DATA(l_package_exists).

    IF sy-subrc <> 0.
      r_response = |Transaction { l_transaction } was not created. The package { l_package } does not exist.|.
      RETURN.
    ENDIF.

    DATA(l_error) = me->_check_recording( i_transaction_code = l_transaction
                                          i_package          = l_package ).

    IF l_error IS NOT INITIAL.
      r_response = |Transaction { l_transaction } was not created. { l_error }|.
      RETURN.
    ENDIF.

    CALL FUNCTION 'RPY_TRANSACTION_INSERT'
      EXPORTING
        transaction         = l_transaction
        program             = l_program
        dynpro              = CONV sychar04( i_screen_number )
        development_class   = l_package
        transport_number    = l_transport_request
        transaction_type    = i_transaction_type
        shorttext           = i_short_description
        html_enabled        = abap_true
        java_enabled        = abap_true
        wingui_enabled      = abap_true
      EXCEPTIONS
        cancelled           = 1
        already_exist       = 2
        permission_error    = 3
        name_not_allowed    = 4
        name_conflict       = 5
        illegal_type        = 6
        object_inconsistent = 7
        db_access_error     = 8
        error_message       = 9
        OTHERS              = 10.

    "The function module raises its exceptions with a message
    CASE sy-subrc.
      WHEN 0.
        "Continue below
      WHEN 2.
        r_response = |Transaction { l_transaction } was not created. It already exists.|.
        RETURN.
      WHEN OTHERS.
        "Also raised for locks and errors in the transport request or package
        r_response = |Transaction { l_transaction } was not created. SAP refused the creation. { me->_get_message( ) }|.
        RETURN.
    ENDCASE.

    "The function module does not check if the database changes were successful
    IF me->_exists( l_transaction ) = abap_false.
      r_response = |Transaction { l_transaction } was not created. Database error.|.
      RETURN.
    ENDIF.

    r_response = |Transaction { l_transaction } created successfully. Original language: { me->_get_iso_code( sy-langu ) }.|
              && |{ me->_get_lock_note( i_transaction_code  = l_transaction
                                        i_transport_request = l_transport_request ) }|.

  ENDMETHOD.

  METHOD _get_transaction.

    CLEAR: e_s_transaction, e_error.

    DATA(l_transaction) = i_transaction_code.

    l_transaction = condense( to_upper( l_transaction ) ).

    IF l_transaction IS INITIAL.
      e_error = |The transaction code is missing.|.
      RETURN.
    ENDIF.

    SELECT SINGLE tcode, pgmna, dypno, cinfo
      FROM tstc
      WHERE tcode = @l_transaction
      INTO @DATA(ls_tstc).

    IF sy-subrc <> 0.
      e_error = |Transaction { l_transaction } not found.|.
      RETURN.
    ENDIF.

    e_s_transaction-code = ls_tstc-tcode.
    e_s_transaction-program = ls_tstc-pgmna.
    e_s_transaction-screen = ls_tstc-dypno.
    e_s_transaction-cinfo = ls_tstc-cinfo.

    SELECT SINGLE param
      FROM tstcp
      WHERE tcode = @l_transaction
      INTO @e_s_transaction-param.

    SELECT SINGLE devclass, masterlang, srcsystem, genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_transaction
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    e_s_transaction-in_tadir = abap_true.
    e_s_transaction-package = ls_tadir-devclass.
    e_s_transaction-language = ls_tadir-masterlang.
    e_s_transaction-system = ls_tadir-srcsystem.
    e_s_transaction-genflag = ls_tadir-genflag.

  ENDMETHOD.

  METHOD _exists.

    r_exists = abap_false.

    SELECT SINGLE @abap_true
      FROM tstc
      WHERE tcode = @i_transaction_code
      INTO @r_exists
      BYPASSING BUFFER.

  ENDMETHOD.

  METHOD _check_change.

    CLEAR: e_s_transaction, e_transport_request, e_error.

    me->_get_transaction(
      EXPORTING
        i_transaction_code = i_transaction_code
      IMPORTING
        e_s_transaction    = e_s_transaction
        e_error            = e_error
    ).

    IF e_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF me->_is_customer_object( e_s_transaction-code ) = abap_false.
      e_error = |The transaction { e_s_transaction-code } cannot be changed. Only transactions in the customer namespaces Z* and Y* are supported.|.
      RETURN.
    ENDIF.

    IF e_s_transaction-in_tadir = abap_false.
      e_error = |The transaction { e_s_transaction-code } cannot be changed. It is not assigned to a package.|.
      RETURN.
    ENDIF.

    IF e_s_transaction-system = 'SAP'.
      e_error = |The transaction { e_s_transaction-code } cannot be changed. It would be a modification of an SAP object.|.
      RETURN.
    ENDIF.

    IF e_s_transaction-genflag IS NOT INITIAL.
      e_error = |The transaction { e_s_transaction-code } cannot be changed. Generated transactions are not supported. The change must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    e_transport_request = condense( to_upper( i_transport_request ) ).

    IF NEW ycl_aai_fc_cts_api( )->is_valid( e_transport_request ) = abap_false.
      e_error = |The transport request { e_transport_request } is invalid.|.
    ENDIF.

  ENDMETHOD.

  METHOD _is_customer_object.

    r_result = xsdbool( i_transaction_code(1) = 'Z' OR i_transaction_code(1) = 'Y' ).

  ENDMETHOD.

  METHOD _describe.

    DATA: l_type       TYPE string,
          l_called     TYPE string,
          l_parameters TYPE string,
          l_program    TYPE string,
          l_class      TYPE string,
          l_method     TYPE string.

    CLEAR r_description.

    DATA(l_param) = condense( CONV string( i_s_transaction-param ) ).

    l_program = i_s_transaction-program.

    "Report transaction, optionally with a variant of the report
    IF i_s_transaction-cinfo O mc_hex_report OR i_s_transaction-cinfo O mc_hex_variant.

      r_description = |{ mc_newline }Type: R (Program and Selection Screen - Report Transaction)|
                   && |{ mc_newline }Program: { l_program }|.

      IF l_param IS NOT INITIAL.
        r_description = |{ r_description }{ mc_newline }Variant: { l_param }|.
      ENDIF.

      RETURN.

    ENDIF.

    IF i_s_transaction-cinfo O mc_hex_menu.
      r_description = |{ mc_newline }Type: M (Area Menu)|.
      RETURN.
    ENDIF.

    "Parameters: /*TCODE FIELD=VALUE; (skip the initial screen) or /NTCODE FIELD=VALUE; (show it)
    FIND REGEX `^/[*N](\S+)\s*(.*)$` IN l_param
      SUBMATCHES l_called l_parameters.

    IF sy-subrc = 0 AND l_called <> mc_oo_framework.

      r_description = |{ mc_newline }Type: P (Parameter Transaction)|
                   && |{ mc_newline }Called transaction: { l_called }|
                   && |{ mc_newline }Skip initial screen: { COND string( WHEN l_param+1(1) = '*' THEN `Yes` ELSE `No` ) }|
                   && |{ mc_newline }Parameters: { condense( l_parameters ) }|.

      RETURN.

    ENDIF.

    "Transaction variant: @TCODE VARIANT or, if it is client-independent, @@TCODE VARIANT
    FIND REGEX `^@@?([^@\s]\S*)\s*(.*)$` IN l_param
      SUBMATCHES l_called l_parameters.

    IF sy-subrc = 0.

      r_description = |{ mc_newline }Type: V (Variant Transaction)|
                   && |{ mc_newline }Called transaction: { l_called }|
                   && |{ mc_newline }Transaction variant: { condense( l_parameters ) }|.

      RETURN.

    ENDIF.

    "Class method: \PROGRAM=...\CLASS=...\METHOD=... or, with the transaction service, CLASS=...;METHOD=...;
    IF i_s_transaction-cinfo O mc_hex_object OR l_called = mc_oo_framework.

      FIND REGEX `CLASS=([^\\;]*)` IN l_param SUBMATCHES l_class.
      FIND REGEX `METHOD=([^\\;]*)` IN l_param SUBMATCHES l_method.
      FIND REGEX `PROGRAM=([^\\;]*)` IN l_param SUBMATCHES l_program.

      r_description = |{ mc_newline }Type: O (Class Method - Object-Oriented Transaction)|.

      "Only for local classes
      IF l_program IS NOT INITIAL.
        r_description = |{ r_description }{ mc_newline }Program: { l_program }|.
      ENDIF.

      r_description = |{ r_description }{ mc_newline }Class: { l_class }|
                   && |{ mc_newline }Method: { l_method }|.

      RETURN.

    ENDIF.

    "Parameter transactions can also start a screen instead of a transaction
    l_type = COND #( WHEN i_s_transaction-cinfo O mc_hex_parameter
                     THEN `P (Parameter Transaction)`
                     ELSE `D (Program and Dynpro - Dialog Transaction)` ).

    r_description = |{ mc_newline }Type: { l_type }|
                 && |{ mc_newline }Program: { l_program }|
                 && |{ mc_newline }Screen: { i_s_transaction-screen }|.

    IF l_param IS NOT INITIAL.
      r_description = |{ r_description }{ mc_newline }Parameters: { l_param }|.
    ENDIF.

  ENDMETHOD.

  METHOD _check_recording.

    DATA: ls_entry        TYPE cts_recording_entry,
          lt_entries      TYPE cts_recording_entries,
          ls_check_result TYPE cts_check_result,
          lt_messages     TYPE cts_messages.

    CLEAR r_error.

    ls_entry-object_entry-object_key-pgmid = mc_pgmid.
    ls_entry-object_entry-object_key-object = mc_object.
    ls_entry-object_entry-object_key-obj_name = i_transaction_code.
    ls_entry-operation = 'I'.
    ls_entry-author = sy-uname.
    ls_entry-devclass = i_package.

    APPEND ls_entry TO lt_entries.

    CALL FUNCTION 'CTS_WBO_API_CHECK_OBJECTS'
      EXPORTING
        recording_entries    = lt_entries
        no_explicit_dbcommit = abap_true
      IMPORTING
        check_result         = ls_check_result
        messages             = lt_messages.

    IF ls_check_result-result = 'S'.
      RETURN.
    ENDIF.

    r_error = |The change cannot be recorded in a transport request.|.

    LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<ls_message>)
      WHERE severity <> 'S'.

      IF <ls_message>-text IS INITIAL.
        r_error = |{ r_error } Message { <ls_message>-arbgb } { <ls_message>-msgnr }.|.
      ELSE.
        r_error = |{ r_error } { condense( <ls_message>-text ) }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _record_translation.

    DATA lt_e071 TYPE trwbo_t_e071.

    DATA l_error TYPE string.

    CLEAR r_error.

    "Changes to objects of local packages are not recorded
    SELECT SINGLE korrflag
      FROM tdevc
      WHERE devclass = @i_s_transaction-package
      INTO @DATA(l_recording).

    IF l_recording IS INITIAL.
      RETURN.
    ENDIF.

    lt_e071 = VALUE #( ( trkorr = i_transport_request
                         pgmid = 'LANG'
                         object = mc_object
                         obj_name = i_s_transaction-code
                         lang = i_language ) ).

    DATA(l_success) = NEW ycl_aai_fc_cts_api( )->add_object(
      EXPORTING
        i_transport_request = i_transport_request
      IMPORTING
        e_error             = l_error
      CHANGING
        ch_t_e071           = lt_e071
    ).

    IF l_success = abap_false.
      r_error = |It could not be added to the transport request { i_transport_request }. { l_error }|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_lock_note.

    CLEAR r_note.

    "The number can be a request or one of its tasks
    SELECT SINGLE strkorr
      FROM e070
      WHERE trkorr = @i_transport_request
      INTO @DATA(l_request).

    IF l_request IS INITIAL.
      l_request = i_transport_request.
    ENDIF.

    SELECT a~trkorr, b~strkorr
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~obj_name = @i_transaction_code
        AND a~lockflag = 'X'
        AND b~trstatus IN ( 'D', 'L' )
      INTO TABLE @DATA(lt_locks).

    LOOP AT lt_locks ASSIGNING FIELD-SYMBOL(<ls_lock>).

      IF <ls_lock>-strkorr IS INITIAL.
        <ls_lock>-strkorr = <ls_lock>-trkorr.
      ENDIF.

      IF <ls_lock>-strkorr <> l_request.
        r_note = |{ mc_newline }The change was recorded in the transport request { <ls_lock>-strkorr }, where the object is locked.|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _unlock.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode         = 'FREE'
        object       = i_transaction_code
        object_class = mc_object
      EXCEPTIONS
        OTHERS       = 0.

  ENDMETHOD.

  METHOD _get_message.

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

    "The language key is case-sensitive, e.g. I is Italian and i is Indonesian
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

  METHOD _get_iso_code.

    DATA l_iso_code TYPE c LENGTH 2.

    CALL FUNCTION 'CONVERSION_EXIT_ISOLA_OUTPUT'
      EXPORTING
        input  = i_language
      IMPORTING
        output = l_iso_code.

    r_iso_code = l_iso_code.

  ENDMETHOD.

ENDCLASS.
