CLASS ycl_aai_fc_message_class_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'MSAG'.

    METHODS create
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_description       TYPE as4text
                i_package           TYPE packname
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_message_class   TYPE yde_aai_fc_message_class
      RETURNING VALUE(r_response) TYPE string.

    METHODS search
      IMPORTING
                i_package           TYPE packname
                i_message_class     TYPE yde_aai_fc_message_class OPTIONAL
                i_short_description TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_description       TYPE as4text
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read_message
      IMPORTING
                i_message_class   TYPE yde_aai_fc_message_class
                i_message_number  TYPE symsgno
                i_language        TYPE spras OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

    METHODS add_message
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_message_number    TYPE symsgno OPTIONAL
                i_message_text      TYPE natxt
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    "The next free number is only used if it is requested, so that the message 000 can be created
    METHODS create_message
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_message_number    TYPE symsgno
                i_use_next_number   TYPE abap_bool
                i_message_text      TYPE natxt
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS update_message
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_message_number    TYPE symsgno
                i_message_text      TYPE natxt
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS delete_message
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_message_number    TYPE symsgno
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read_all_messages
      IMPORTING
                i_message_class   TYPE yde_aai_fc_message_class
      RETURNING VALUE(r_response) TYPE string.

    METHODS set_translation
      IMPORTING
                i_message_class     TYPE yde_aai_fc_message_class
                i_message_number    TYPE symsgno
                i_transport_request TYPE yde_aai_fc_transport_request
                i_language          TYPE spras
                i_message_text      TYPE natxt
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_translation
      IMPORTING
                i_message_class   TYPE yde_aai_fc_message_class
                i_message_number  TYPE symsgno OPTIONAL
                i_language        TYPE spras
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_newline            TYPE c LENGTH 1 VALUE cl_abap_char_utilities=>newline,
               mc_object_message     TYPE e071-object VALUE 'MESS',
               mc_object_description TYPE e071-object VALUE 'MSAD',
               mc_docu_id            TYPE dokil-id VALUE 'NA',
               mc_self_explanatory   TYPE doku_selfd VALUE '3'.

    TYPES: BEGIN OF ty_message_class_s,
             name     TYPE yde_aai_fc_message_class,
             language TYPE spras,
             package  TYPE tadir-devclass,
             system   TYPE tadir-srcsystem,
             genflag  TYPE tadir-genflag,
             in_tadir TYPE abap_bool,
           END OF ty_message_class_s.

    METHODS _get_message_class
      IMPORTING
        i_message_class   TYPE yde_aai_fc_message_class
      EXPORTING
        e_s_message_class TYPE ty_message_class_s
        e_error           TYPE string.

    METHODS _check_change
      IMPORTING
        i_s_message_class   TYPE ty_message_class_s
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_transport_request TYPE trkorr
        e_error             TYPE string.

    METHODS _message_exists
      IMPORTING
                i_message_class  TYPE yde_aai_fc_message_class
                i_message_number TYPE symsgno
                i_language       TYPE spras OPTIONAL
      RETURNING VALUE(r_exists)  TYPE abap_bool.

    METHODS _lock_message
      IMPORTING
                i_message_class  TYPE yde_aai_fc_message_class
                i_message_number TYPE symsgno
                i_language       TYPE spras
      RETURNING VALUE(r_error)   TYPE string.

    METHODS _unlock_message
      IMPORTING
        i_message_class  TYPE yde_aai_fc_message_class
        i_message_number TYPE symsgno
        i_language       TYPE spras.

    METHODS _lock_message_class
      IMPORTING
                i_message_class TYPE yde_aai_fc_message_class
      RETURNING VALUE(r_error)  TYPE string.

    METHODS _unlock_message_class
      IMPORTING
        i_message_class TYPE yde_aai_fc_message_class.

    METHODS _record
      IMPORTING
        i_pgmid             TYPE e071-pgmid DEFAULT 'LIMU'
        i_object            TYPE e071-object
        i_object_name       TYPE csequence
        i_package           TYPE tadir-devclass
        i_transport_request TYPE trkorr
        i_check_only        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        e_note              TYPE string
        e_error             TYPE string.

    METHODS _get_cts_messages
      IMPORTING
                i_t_messages      TYPE cts_messages
      RETURNING VALUE(r_messages) TYPE string.

    METHODS _delete_long_text
      IMPORTING
                i_s_message_class   TYPE ty_message_class_s
                i_message_number    TYPE symsgno
                i_transport_request TYPE trkorr
      RETURNING VALUE(r_note)       TYPE string.

    METHODS _list_messages
      IMPORTING
                i_s_message_class TYPE ty_message_class_s
      RETURNING VALUE(r_list)     TYPE string.

    METHODS _get_next_number
      IMPORTING
        i_message_class  TYPE yde_aai_fc_message_class
      EXPORTING
        e_message_number TYPE symsgno
        e_found          TYPE abap_bool.

    METHODS _determine_language
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_language) TYPE spras.

    METHODS _get_iso_code
      IMPORTING
                i_language        TYPE spras
      RETURNING VALUE(r_iso_code) TYPE string.

ENDCLASS.



CLASS ycl_aai_fc_message_class_tools IMPLEMENTATION.

  METHOD create.

    CLEAR r_response.

    DATA(l_message_class) = i_message_class.

    l_message_class = condense( to_upper( l_message_class ) ).

    IF l_message_class IS INITIAL.
      r_response = |The message class was not created. The name is missing.|.
      RETURN.
    ENDIF.

    IF NOT matches( val = l_message_class regex = '(/[A-Z0-9_]+/)?[A-Z][A-Z0-9_]*' ).
      r_response = |Message class { l_message_class } was not created. The name is invalid. Only letters, digits, underscores and a namespace (/NAMESPACE/) are allowed.|.
      RETURN.
    ENDIF.

    "Only the message class itself is checked. If a previous creation failed, there can be an entry in the
    "object directory (TADIR) without message class. In this case, the creation can be repeated.
    IF cl_adt_message_class_api=>exists( iv_name = l_message_class ) = abap_true.
      r_response = |The message class { l_message_class } already exists.|.
      RETURN.
    ENDIF.

    IF i_description IS INITIAL.
      r_response = |Message class { l_message_class } was not created. The description is missing.|.
      RETURN.
    ENDIF.

    DATA(l_transport_request) = CONV trkorr( condense( to_upper( i_transport_request ) ) ).

    IF NEW ycl_aai_fc_cts_api( )->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT SINGLE @abap_true
      FROM tdevc
      WHERE devclass = @l_package
      INTO @DATA(l_package_exists).

    IF sy-subrc <> 0.
      r_response = |Message class { l_message_class } was not created. The package { l_package } does not exist.|.
      RETURN.
    ENDIF.

    r_response = me->_lock_message_class( l_message_class ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_success) = cl_adt_message_class_api=>create(
                        iv_name              = CONV #( l_message_class )
                        iv_description       = CONV #( i_description )
                        iv_package           = l_package
                        iv_transport_request = l_transport_request
                      ).

    me->_unlock_message_class( l_message_class ).

    IF l_success = abap_false.

      r_response = |An error occurred while creating the message class { l_message_class }.|.

      "The API returns no reason. The most frequent ones come from the transport system
      me->_record(
        EXPORTING
          i_pgmid             = mc_pgmid
          i_object            = mc_object
          i_object_name       = l_message_class
          i_package           = l_package
          i_transport_request = l_transport_request
          i_check_only        = abap_true
        IMPORTING
          e_error             = DATA(l_error)
      ).

      IF l_error IS NOT INITIAL.
        r_response = |{ r_response } { l_error }|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |Message class { l_message_class } created successfully.|.

  ENDMETHOD.

  METHOD read.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    SELECT sprsl, stext
      FROM t100t
      WHERE arbgb = @ls_message_class-name
      INTO TABLE @DATA(lt_texts).

    "Description in the original language or, if there is none, in the logon language
    DATA(l_description) = VALUE #( lt_texts[ sprsl = ls_message_class-language ]-stext
                                   DEFAULT VALUE #( lt_texts[ sprsl = sy-langu ]-stext OPTIONAL ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = ls_message_class-name
        i_pgmid             = mc_pgmid
        i_object            = mc_object
      IMPORTING
        e_transport_request = DATA(l_current_transport_request)
    ).

    r_response = |Message Class: { ls_message_class-name }|.
    r_response = |{ r_response }{ mc_newline }Description: { l_description }|.
    r_response = |{ r_response }{ mc_newline }Package: { ls_message_class-package }|.
    r_response = |{ r_response }{ mc_newline }Original Language: { me->_get_iso_code( ls_message_class-language ) }|.

    IF l_current_transport_request IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Transport Request: { l_current_transport_request }|.
    ENDIF.

    DATA(l_list) = me->_list_messages( ls_message_class ).

    IF l_list IS INITIAL.
      r_response = |{ r_response }{ mc_newline }Messages: the message class has no messages|.
    ELSE.
      r_response = |{ r_response }{ mc_newline }Messages:{ l_list }|.
    ENDIF.

  ENDMETHOD.

  METHOD search.

    DATA: l_message_class     TYPE string,
          l_short_description TYPE string,
          l_description       TYPE string.

    CLEAR r_response.

    DATA(l_package) = i_package.

    l_package = condense( to_upper( l_package ) ).

    SELECT obj_name AS name, masterlang
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND devclass = @l_package
        AND delflag = @space
      ORDER BY obj_name
      INTO TABLE @DATA(lt_message_classes).             "#EC CI_GENBUFF

    IF sy-subrc <> 0.
      r_response = |No message class found in package { l_package }.|.
      RETURN.
    ENDIF.

    SELECT a~obj_name AS name, b~sprsl, b~stext
      FROM tadir AS a INNER JOIN t100t AS b
      ON b~arbgb = a~obj_name
      WHERE a~pgmid = @mc_pgmid
        AND a~object = @mc_object
        AND a~devclass = @l_package
        AND a~delflag = @space
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF #EC CI_BUFFJOIN

    SORT lt_texts BY name sprsl.

    l_message_class = |*{ condense( i_message_class ) }*|.

    l_short_description = |*{ condense( i_short_description ) }*|.

    LOOP AT lt_message_classes ASSIGNING FIELD-SYMBOL(<ls_message_class>).

      IF i_message_class IS NOT INITIAL AND NOT <ls_message_class>-name CP l_message_class.
        CONTINUE.
      ENDIF.

      "Description in the original language or, if there is none, in any other language
      l_description = VALUE #( lt_texts[ name = <ls_message_class>-name
                                         sprsl = <ls_message_class>-masterlang ]-stext
                               DEFAULT VALUE #( lt_texts[ name = <ls_message_class>-name ]-stext OPTIONAL ) ).

      IF i_short_description IS NOT INITIAL AND NOT l_description CP l_short_description.
        CONTINUE.
      ENDIF.

      IF r_response IS NOT INITIAL.
        r_response = |{ r_response }{ mc_newline }{ mc_newline }|.
      ENDIF.

      r_response = |{ r_response }Message Class: { <ls_message_class>-name }{ mc_newline }|.
      r_response = |{ r_response }Description: { l_description }|.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = |No message class matching the search criteria found in package { l_package }.|.
    ENDIF.

  ENDMETHOD.

  METHOD update.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF i_description IS INITIAL.
      r_response = |Message class { ls_message_class-name } was not updated. The description is missing.|.
      RETURN.
    ENDIF.

    "The SAP API always saves the description in the logon language
    IF ls_message_class-language <> sy-langu.
      r_response = |Message class { ls_message_class-name } was not updated. Its original language is { me->_get_iso_code( ls_message_class-language ) }, |
                && |but the logon language is { me->_get_iso_code( sy-langu ) }. The description can only be changed with a logon in the original language.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_s_message_class   = ls_message_class
        i_transport_request = i_transport_request
      IMPORTING
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    r_response = me->_lock_message_class( ls_message_class-name ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    "The change is recorded here because the API would record the wrong object type (MESS instead of MSAD),
    "and only after saving the description
    me->_record(
      EXPORTING
        i_object            = mc_object_description
        i_object_name       = ls_message_class-name
        i_package           = ls_message_class-package
        i_transport_request = l_transport_request
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = DATA(l_error)
    ).

    IF l_error IS NOT INITIAL.
      me->_unlock_message_class( ls_message_class-name ).
      r_response = |Message class { ls_message_class-name } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    DATA(l_success) = cl_adt_message_class_api=>update_class(
                        iv_msg_class_name = CONV #( ls_message_class-name )
                        iv_short_text     = i_description
                        iv_package        = ls_message_class-package
                      ).

    me->_unlock_message_class( ls_message_class-name ).

    IF l_success = abap_false.
      r_response = |An error occurred while updating the message class { ls_message_class-name }.|.
      RETURN.
    ENDIF.

    r_response = |Message class { ls_message_class-name } updated successfully.{ l_note }|.

  ENDMETHOD.

  METHOD add_message.

    "This method is called by the chat, which cannot distinguish the number 000 from a missing number
    r_response = me->create_message( i_message_class     = i_message_class
                                     i_message_number    = i_message_number
                                     i_use_next_number   = xsdbool( i_message_number IS INITIAL )
                                     i_message_text      = i_message_text
                                     i_transport_request = i_transport_request ).

  ENDMETHOD.

  METHOD create_message.

    DATA l_message_number TYPE symsgno.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF i_message_text IS INITIAL.
      r_response = |The message was not created. The message text is missing.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_s_message_class   = ls_message_class
        i_transport_request = i_transport_request
      IMPORTING
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF i_use_next_number = abap_true.

      me->_get_next_number(
        EXPORTING
          i_message_class  = ls_message_class-name
        IMPORTING
          e_message_number = l_message_number
          e_found          = DATA(l_found)
      ).

      IF l_found = abap_false.
        r_response = |The message was not created. The message class { ls_message_class-name } has no free number from 001 to 999.|.
        RETURN.
      ENDIF.

    ELSE.
      l_message_number = i_message_number.
    ENDIF.

    r_response = me->_lock_message( i_message_class  = ls_message_class-name
                                    i_message_number = l_message_number
                                    i_language       = ls_message_class-language ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    "The API would overwrite an existing message
    IF me->_message_exists( i_message_class  = ls_message_class-name
                            i_message_number = l_message_number ) = abap_true.

      me->_unlock_message( i_message_class  = ls_message_class-name
                           i_message_number = l_message_number
                           i_language       = ls_message_class-language ).

      r_response = |Message { l_message_number } was not created. It already exists in message class { ls_message_class-name }. Update the message instead.|.

      RETURN.

    ENDIF.

    me->_record(
      EXPORTING
        i_object            = mc_object_message
        i_object_name       = |{ ls_message_class-name }{ l_message_number }|
        i_package           = ls_message_class-package
        i_transport_request = l_transport_request
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = DATA(l_error)
    ).

    IF l_error IS NOT INITIAL.

      me->_unlock_message( i_message_class  = ls_message_class-name
                           i_message_number = l_message_number
                           i_language       = ls_message_class-language ).

      r_response = |Message { l_message_number } was not created. { l_error }|.

      RETURN.

    ENDIF.

    DATA(l_success) = cl_adt_message_class_api=>update_message(
                        iv_name         = CONV #( ls_message_class-name )
                        iv_language     = ls_message_class-language
                        it_message      = VALUE #( ( message_no = l_message_number text = i_message_text ) )
                        iv_package      = ls_message_class-package
                        iv_update_u_tab = abap_true
                      ).

    IF l_success = abap_true.

      DATA(l_docu_object) = CONV dokil-object( |{ ls_message_class-name }{ l_message_number }| ).

      SELECT SINGLE @abap_true
        FROM dokil
        WHERE id = @mc_docu_id
          AND object = @l_docu_object
        INTO @DATA(l_docu_exists).

      "New messages are self-explanatory, as in SE91. An existing long text would be deleted by the API
      IF l_docu_exists = abap_false.
        cl_adt_message_class_api=>update_self_def( iv_msg_class = ls_message_class-name
                                                   iv_msg_no    = CONV #( l_message_number )
                                                   iv_self_def  = mc_self_explanatory ).
      ENDIF.

    ENDIF.

    me->_unlock_message( i_message_class  = ls_message_class-name
                         i_message_number = l_message_number
                         i_language       = ls_message_class-language ).

    IF l_success = abap_false.
      r_response = |An error occurred while adding the message { l_message_number }.|.
      RETURN.
    ENDIF.

    r_response = |Message { l_message_number } added successfully. Language: { me->_get_iso_code( ls_message_class-language ) }.{ l_note }|.

  ENDMETHOD.

  METHOD update_message.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    "The API would create a missing message
    IF me->_message_exists( i_message_class  = ls_message_class-name
                            i_message_number = i_message_number ) = abap_false.
      r_response = |Message { i_message_number } was not updated. It does not exist in message class { ls_message_class-name }.|.
      RETURN.
    ENDIF.

    IF i_message_text IS INITIAL.
      r_response = |Message { i_message_number } was not updated. The message text is missing.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_s_message_class   = ls_message_class
        i_transport_request = i_transport_request
      IMPORTING
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    r_response = me->_lock_message( i_message_class  = ls_message_class-name
                                    i_message_number = i_message_number
                                    i_language       = ls_message_class-language ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    me->_record(
      EXPORTING
        i_object            = mc_object_message
        i_object_name       = |{ ls_message_class-name }{ i_message_number }|
        i_package           = ls_message_class-package
        i_transport_request = l_transport_request
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = DATA(l_error)
    ).

    IF l_error IS INITIAL.

      DATA(l_success) = cl_adt_message_class_api=>update_message(
                          iv_name     = CONV #( ls_message_class-name )
                          iv_language = ls_message_class-language
                          it_message  = VALUE #( ( message_no = i_message_number text = i_message_text ) )
                          iv_package  = ls_message_class-package
                        ).

    ENDIF.

    me->_unlock_message( i_message_class  = ls_message_class-name
                         i_message_number = i_message_number
                         i_language       = ls_message_class-language ).

    IF l_error IS NOT INITIAL.
      r_response = |Message { i_message_number } was not updated. { l_error }|.
      RETURN.
    ENDIF.

    IF l_success = abap_false.
      r_response = |An error occurred while updating the message { i_message_number }.|.
      RETURN.
    ENDIF.

    r_response = |Message { i_message_number } updated successfully. Language: { me->_get_iso_code( ls_message_class-language ) }.{ l_note }|.

  ENDMETHOD.

  METHOD delete_message.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF me->_message_exists( i_message_class  = ls_message_class-name
                            i_message_number = i_message_number ) = abap_false.
      r_response = |Message { i_message_number } was not deleted. It does not exist in message class { ls_message_class-name }.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_s_message_class   = ls_message_class
        i_transport_request = i_transport_request
      IMPORTING
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    "The message is deleted in all languages, so the whole message class is locked
    r_response = me->_lock_message_class( ls_message_class-name ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    me->_record(
      EXPORTING
        i_object            = mc_object_message
        i_object_name       = |{ ls_message_class-name }{ i_message_number }|
        i_package           = ls_message_class-package
        i_transport_request = l_transport_request
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = DATA(l_error)
    ).

    IF l_error IS INITIAL.

      DATA(l_success) = cl_adt_message_class_api=>delete(
                          iv_name    = CONV #( ls_message_class-name )
                          iv_number  = i_message_number
                          iv_package = ls_message_class-package
                        ).

      IF l_success = abap_true.
        l_note = |{ l_note }{ me->_delete_long_text( i_s_message_class   = ls_message_class
                                                     i_message_number    = i_message_number
                                                     i_transport_request = l_transport_request ) }|.
      ENDIF.

    ENDIF.

    me->_unlock_message_class( ls_message_class-name ).

    IF l_error IS NOT INITIAL.
      r_response = |Message { i_message_number } was not deleted. { l_error }|.
      RETURN.
    ENDIF.

    IF l_success = abap_false.
      r_response = |An error occurred while deleting the message { i_message_number }.|.
      RETURN.
    ENDIF.

    r_response = |Message { i_message_number } deleted successfully.{ l_note }|.

  ENDMETHOD.

  METHOD read_all_messages.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_list) = me->_list_messages( ls_message_class ).

    IF l_list IS INITIAL.
      r_response = |The message class { ls_message_class-name } has no messages.|.
      RETURN.
    ENDIF.

    r_response = |The message class { ls_message_class-name } has the following messages:{ l_list }|.

  ENDMETHOD.

  METHOD read_message.

    DATA l_languages TYPE string.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_language) = ls_message_class-language.

    IF i_language IS NOT INITIAL.

      l_language = me->_determine_language( i_language ).

      IF l_language IS INITIAL.
        r_response = |The language { i_language } is unknown.|.
        RETURN.
      ENDIF.

    ENDIF.

    SELECT sprsl, text
      FROM t100
      WHERE arbgb = @ls_message_class-name
        AND msgnr = @i_message_number
      ORDER BY sprsl
      INTO TABLE @DATA(lt_texts).                       "#EC CI_GENBUFF

    IF lt_texts IS INITIAL.
      r_response = |The message { i_message_number } does not exist in message class { ls_message_class-name }.|.
      RETURN.
    ENDIF.

    LOOP AT lt_texts ASSIGNING FIELD-SYMBOL(<ls_text>).
      l_languages = |{ l_languages }{ COND string( WHEN l_languages IS NOT INITIAL THEN `, ` ) }{ me->_get_iso_code( <ls_text>-sprsl ) }|.
    ENDLOOP.

    READ TABLE lt_texts ASSIGNING <ls_text>
      WITH KEY sprsl = l_language.

    IF sy-subrc <> 0.
      r_response = |The message { i_message_number } has no text in language { me->_get_iso_code( l_language ) }. Available languages: { l_languages }.|.
      RETURN.
    ENDIF.

    r_response = |Message Class: { ls_message_class-name }|.
    r_response = |{ r_response }{ mc_newline }Message Number: { i_message_number }|.
    r_response = |{ r_response }{ mc_newline }Message Text: { <ls_text>-text }|.
    r_response = |{ r_response }{ mc_newline }Language: { me->_get_iso_code( l_language ) }|.
    r_response = |{ r_response }{ mc_newline }Original Language: { me->_get_iso_code( ls_message_class-language ) }|.
    r_response = |{ r_response }{ mc_newline }Available Languages: { l_languages }|.

  ENDMETHOD.

  METHOD get_translation.

    DATA lt_rng_number TYPE RANGE OF t100-msgnr.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    "The chat cannot distinguish the number 000 from a missing number. All messages are returned
    IF i_message_number IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = i_message_number ) TO lt_rng_number.
    ENDIF.

    SELECT msgnr, text
      FROM t100
      WHERE sprsl = @l_language
        AND arbgb = @ls_message_class-name
        AND msgnr IN @lt_rng_number
      ORDER BY msgnr
      INTO TABLE @DATA(lt_messages).

    DATA(l_iso_code) = me->_get_iso_code( l_language ).

    IF lt_messages IS INITIAL.

      IF i_message_number IS INITIAL.
        r_response = |The message class { ls_message_class-name } has no messages in language { l_iso_code }.|.
      ELSE.
        r_response = |The message { i_message_number } of message class { ls_message_class-name } has no text in language { l_iso_code }.|.
      ENDIF.

      RETURN.

    ENDIF.

    r_response = |The message class { ls_message_class-name } has the following messages in language { l_iso_code }:|.

    LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<ls_message>).
      r_response = |{ r_response }{ mc_newline } - '{ <ls_message>-msgnr }' { <ls_message>-text }|.
    ENDLOOP.

  ENDMETHOD.

  METHOD set_translation.

    DATA lt_e071 TYPE trwbo_t_e071.

    DATA: l_error   TYPE string,
          l_success TYPE abap_bool.

    CLEAR r_response.

    me->_get_message_class(
      EXPORTING
        i_message_class   = i_message_class
      IMPORTING
        e_s_message_class = DATA(ls_message_class)
        e_error           = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |Message { i_message_number } was not translated. The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    IF l_language = ls_message_class-language.
      r_response = |Message { i_message_number } was not translated. The target language is the original language of the message class. Update the message instead.|.
      RETURN.
    ENDIF.

    "The API would create a message that exists only in the target language
    IF me->_message_exists( i_message_class  = ls_message_class-name
                            i_message_number = i_message_number
                            i_language       = ls_message_class-language ) = abap_false.
      r_response = |Message { i_message_number } was not translated. It does not exist in the original language ({ me->_get_iso_code( ls_message_class-language ) }) of message class { ls_message_class-name }.|.
      RETURN.
    ENDIF.

    IF i_message_text IS INITIAL.
      r_response = |Message { i_message_number } was not translated. The message text is missing.|.
      RETURN.
    ENDIF.

    me->_check_change(
      EXPORTING
        i_s_message_class   = ls_message_class
        i_transport_request = i_transport_request
      IMPORTING
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    r_response = me->_lock_message( i_message_class  = ls_message_class-name
                                    i_message_number = i_message_number
                                    i_language       = l_language ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    "Only the language is recorded. The message itself is not changed
    lt_e071 = VALUE #( ( trkorr = l_transport_request
                         pgmid = 'LANG'
                         object = mc_object_message
                         obj_name = |{ ls_message_class-name }{ i_message_number }|
                         lang = l_language ) ).

    DATA(l_recorded) = NEW ycl_aai_fc_cts_api( )->add_object(
      EXPORTING
        i_transport_request = l_transport_request
      IMPORTING
        e_error             = l_error
      CHANGING
        ch_t_e071           = lt_e071
    ).

    IF l_recorded = abap_true.

      l_success = cl_adt_message_class_api=>update_message(
                    iv_name     = CONV #( ls_message_class-name )
                    iv_language = l_language
                    it_message  = VALUE #( ( message_no = i_message_number text = i_message_text ) )
                    iv_package  = ls_message_class-package
                  ).

    ENDIF.

    me->_unlock_message( i_message_class  = ls_message_class-name
                         i_message_number = i_message_number
                         i_language       = l_language ).

    IF l_recorded = abap_false.
      r_response = |Message { i_message_number } was not translated. It was not possible to add it to the transport request { l_transport_request }. { l_error }|.
      RETURN.
    ENDIF.

    IF l_success = abap_false.
      r_response = |An error occurred while updating the message { i_message_number } in language { me->_get_iso_code( l_language ) }.|.
      RETURN.
    ENDIF.

    r_response = |Translation updated successfully. Message: { i_message_number }. Target language: { me->_get_iso_code( l_language ) }.|.

  ENDMETHOD.

  METHOD _get_message_class.

    CLEAR: e_s_message_class, e_error.

    DATA(l_message_class) = i_message_class.

    l_message_class = condense( to_upper( l_message_class ) ).

    SELECT SINGLE masterlang
      FROM t100a
      WHERE arbgb = @l_message_class
      INTO @DATA(l_language).

    IF sy-subrc <> 0.
      e_error = |Message class { l_message_class } not found.|.
      RETURN.
    ENDIF.

    e_s_message_class-name = l_message_class.
    e_s_message_class-language = l_language.

    SELECT SINGLE devclass, masterlang, srcsystem, genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_message_class
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    e_s_message_class-in_tadir = abap_true.
    e_s_message_class-package = ls_tadir-devclass.
    e_s_message_class-system = ls_tadir-srcsystem.
    e_s_message_class-genflag = ls_tadir-genflag.

    IF ls_tadir-masterlang IS NOT INITIAL.
      e_s_message_class-language = ls_tadir-masterlang.
    ENDIF.

  ENDMETHOD.

  METHOD _check_change.

    CLEAR: e_transport_request, e_error.

    IF i_s_message_class-in_tadir = abap_false.
      e_error = |The message class { i_s_message_class-name } cannot be changed. It is not assigned to a package.|.
      RETURN.
    ENDIF.

    IF i_s_message_class-genflag IS NOT INITIAL.
      e_error = |The message class { i_s_message_class-name } cannot be changed. Generated message classes are not supported. The change must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    IF i_s_message_class-system = 'SAP'.
      e_error = |The message class { i_s_message_class-name } cannot be changed. It would be a modification of an SAP object.|.
      RETURN.
    ENDIF.

    e_transport_request = condense( to_upper( i_transport_request ) ).

    IF NEW ycl_aai_fc_cts_api( )->is_valid( e_transport_request ) = abap_false.
      e_error = |The transport request { e_transport_request } is invalid.|.
    ENDIF.

  ENDMETHOD.

  METHOD _message_exists.

    DATA lt_rng_language TYPE RANGE OF t100-sprsl.

    r_exists = abap_false.

    "Without language, the message is searched in all languages
    IF i_language IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = i_language ) TO lt_rng_language.
    ENDIF.

    SELECT sprsl
      FROM t100
      WHERE sprsl IN @lt_rng_language
        AND arbgb = @i_message_class
        AND msgnr = @i_message_number
      INTO TABLE @DATA(lt_languages)
      UP TO 1 ROWS.                                     "#EC CI_GENBUFF

    r_exists = xsdbool( lt_languages IS NOT INITIAL ).

  ENDMETHOD.

  METHOD _lock_message.

    CLEAR r_error.

    "The lock function expects type CHAR. The type NUMC of the message number would cause a short dump
    DATA(l_msgnr) = CONV t100-msgnr( i_message_number ).

    CALL FUNCTION 'ENQUEUE_ES_MSGSI'
      EXPORTING
        arbgb          = i_message_class
        sprsl          = i_language
        msgnr          = l_msgnr
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.

    CASE sy-subrc.
      WHEN 0.
        RETURN.
      WHEN 1.
        r_error = |The message { i_message_number } of message class { i_message_class } was not changed. It is locked by user { sy-msgv1 }.|.
      WHEN OTHERS.
        r_error = |The message { i_message_number } of message class { i_message_class } was not changed. It could not be locked.|.
    ENDCASE.

  ENDMETHOD.

  METHOD _unlock_message.

    DATA(l_msgnr) = CONV t100-msgnr( i_message_number ).

    CALL FUNCTION 'DEQUEUE_ES_MSGSI'
      EXPORTING
        arbgb = i_message_class
        sprsl = i_language
        msgnr = l_msgnr.

  ENDMETHOD.

  METHOD _lock_message_class.

    CLEAR r_error.

    CALL FUNCTION 'ENQUEUE_ES_MSGID'
      EXPORTING
        arbgb          = i_message_class
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.

    CASE sy-subrc.
      WHEN 0.
        RETURN.
      WHEN 1.
        r_error = |The message class { i_message_class } was not changed. It is locked by user { sy-msgv1 }.|.
      WHEN OTHERS.
        r_error = |The message class { i_message_class } was not changed. It could not be locked.|.
    ENDCASE.

  ENDMETHOD.

  METHOD _unlock_message_class.

    CALL FUNCTION 'DEQUEUE_ES_MSGID'
      EXPORTING
        arbgb = i_message_class.

  ENDMETHOD.

  METHOD _record.

    DATA: ls_entry        TYPE cts_recording_entry,
          lt_entries      TYPE cts_recording_entries,
          ls_check_result TYPE cts_check_result,
          ls_request      TYPE cts_request,
          lt_messages     TYPE cts_messages.

    DATA l_result TYPE cts_result.

    CLEAR: e_note, e_error.

    ls_entry-object_entry-object_key-pgmid = i_pgmid.
    ls_entry-object_entry-object_key-object = i_object.
    ls_entry-object_entry-object_key-obj_name = i_object_name.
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

    IF ls_check_result-result <> 'S'.
      e_error = |The change cannot be recorded in a transport request. { me->_get_cts_messages( lt_messages ) }|.
      RETURN.
    ENDIF.

    "Changes to objects of local packages are not recorded
    IF i_check_only = abap_true OR ls_check_result-recording = abap_false.
      RETURN.
    ENDIF.

    CLEAR lt_messages.

    CALL FUNCTION 'CTS_WBO_API_INSERT_OBJECTS'
      EXPORTING
        recording_entries    = lt_entries
        trkorr               = i_transport_request
        no_explicit_dbcommit = abap_true
      IMPORTING
        result               = l_result
        messages             = lt_messages
        request              = ls_request.

    IF l_result <> 'S'.
      e_error = |It was not possible to add the change to the transport request { i_transport_request }. { me->_get_cts_messages( lt_messages ) }|.
      RETURN.
    ENDIF.

    DATA(l_recorded_in) = ls_request-req_header-trkorr.

    IF l_recorded_in IS INITIAL OR l_recorded_in = i_transport_request.
      RETURN.
    ENDIF.

    "The change can be recorded in a task of the given request, or the given number can be a task
    SELECT SINGLE @abap_true
      FROM e070
      WHERE ( trkorr = @l_recorded_in AND strkorr = @i_transport_request )
         OR ( trkorr = @i_transport_request AND strkorr = @l_recorded_in )
      INTO @DATA(l_same_request).

    IF l_same_request = abap_false.
      e_note = |{ mc_newline }The change was recorded in the transport request { l_recorded_in }, where the object is locked.|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_cts_messages.

    CLEAR r_messages.

    LOOP AT i_t_messages ASSIGNING FIELD-SYMBOL(<ls_message>)
      WHERE severity <> 'S'.

      IF r_messages IS NOT INITIAL.
        r_messages = |{ r_messages } |.
      ENDIF.

      IF <ls_message>-text IS INITIAL.
        r_messages = |{ r_messages }Message { <ls_message>-arbgb } { <ls_message>-msgnr }.|.
      ELSE.
        r_messages = |{ r_messages }{ condense( <ls_message>-text ) }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _delete_long_text.

    CLEAR r_note.

    DATA(l_docu_object) = CONV dokil-object( |{ i_s_message_class-name }{ i_message_number }| ).

    SELECT id
      FROM dokil
      WHERE object = @l_docu_object
      INTO TABLE @DATA(lt_docu).                        "#EC CI_GENBUFF

    IF NOT line_exists( lt_docu[ id = mc_docu_id ] ).
      RETURN.
    ENDIF.

    "The API deletes the documentation of all objects with this name, e.g. also of a data element
    LOOP AT lt_docu TRANSPORTING NO FIELDS
      WHERE id <> mc_docu_id.
      r_note = |{ mc_newline }The long text was not deleted, because there is another documentation object with the same name. It must be deleted manually by the ABAP developer.|.
      RETURN.
    ENDLOOP.

    DATA(l_success) = cl_adt_message_class_api=>delete_long_text(
                        iv_msg_class         = CONV #( i_s_message_class-name )
                        iv_msg_no            = i_message_number
                        iv_package           = i_s_message_class-package
                        iv_transport_request = i_transport_request
                      ).

    IF l_success = abap_false.
      r_note = |{ mc_newline }The long text could not be deleted.|.
    ENDIF.

  ENDMETHOD.

  METHOD _list_messages.

    CLEAR r_list.

    SELECT msgnr, sprsl, text
      FROM t100
      WHERE sprsl = @i_s_message_class-language
        AND arbgb = @i_s_message_class-name
      INTO TABLE @DATA(lt_messages).

    "Messages without text in the original language are shown in one of the other languages
    SELECT a~msgnr, a~sprsl, a~text
      FROM t100 AS a
      WHERE a~arbgb = @i_s_message_class-name
        AND a~sprsl <> @i_s_message_class-language
        AND NOT EXISTS ( SELECT b~msgnr
                           FROM t100 AS b
                           WHERE b~sprsl = @i_s_message_class-language
                             AND b~arbgb = a~arbgb
                             AND b~msgnr = a~msgnr )
      APPENDING TABLE @lt_messages.                     "#EC CI_GENBUFF #EC CI_BUFFSUBQ

    SORT lt_messages BY msgnr sprsl.

    DELETE ADJACENT DUPLICATES FROM lt_messages COMPARING msgnr.

    LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<ls_message>).

      r_list = |{ r_list }{ mc_newline } - '{ <ls_message>-msgnr }' { <ls_message>-text }|.

      IF <ls_message>-sprsl <> i_s_message_class-language.
        r_list = |{ r_list } (only in language { me->_get_iso_code( <ls_message>-sprsl ) }, no text in the original language)|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_next_number.

    CLEAR: e_message_number, e_found.

    "All languages are considered
    SELECT DISTINCT msgnr
      FROM t100
      WHERE arbgb = @i_message_class
      INTO TABLE @DATA(lt_numbers).                     "#EC CI_GENBUFF #EC CI_BYPASS

    SORT lt_numbers BY msgnr.

    DO 999 TIMES.

      e_message_number = sy-index.

      READ TABLE lt_numbers TRANSPORTING NO FIELDS
        WITH KEY msgnr = e_message_number
        BINARY SEARCH.

      IF sy-subrc <> 0.
        e_found = abap_true.
        RETURN.
      ENDIF.

    ENDDO.

    CLEAR e_message_number.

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
