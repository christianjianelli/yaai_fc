CLASS ycl_aai_fc_text_pool_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_pgmid  TYPE e071-pgmid VALUE 'R3TR',
               mc_object TYPE e071-object VALUE 'PROG'.

    "Creates text symbols in the original language of the program. Selection texts are changed with update
    METHODS create
      IMPORTING
                i_program_name      TYPE programm
                i_language          TYPE spras OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_t_text_elements   TYPE yyt_aai_fc_text_pool
      RETURNING VALUE(r_response)   TYPE string.

    METHODS read
      IMPORTING
                i_program_name    TYPE programm
                i_language        TYPE spras OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

    "Changes text symbols and selection texts in the original language of the program
    METHODS update
      IMPORTING
                i_program_name      TYPE programm
                i_language          TYPE spras OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
                i_t_text_elements   TYPE yyt_aai_fc_text_pool
      RETURNING VALUE(r_response)   TYPE string.

    METHODS delete
      IMPORTING
                i_program_name      TYPE programm
                i_text_element_key  TYPE textpoolky
                i_language          TYPE spras OPTIONAL
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS translate
      IMPORTING
                i_program_name      TYPE programm
                i_language          TYPE spras
                i_transport_request TYPE yde_aai_fc_transport_request
                i_t_text_elements   TYPE yyt_aai_fc_text_pool
      RETURNING VALUE(r_response)   TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_newline              TYPE c LENGTH 1 VALUE cl_abap_char_utilities=>newline,
               mc_object_text          TYPE e071-object VALUE 'REPT',
               mc_symbol               TYPE textpool-id VALUE 'I',
               mc_selection            TYPE textpool-id VALUE 'S',
               mc_title                TYPE textpool-id VALUE 'R',
               mc_dictionary           TYPE c LENGTH 1 VALUE 'D',
               mc_max_length_symbol    TYPE i VALUE 132,
               mc_max_length_selection TYPE i VALUE 30.

    TYPES: BEGIN OF ty_program_s,
             name     TYPE programm,
             language TYPE spras,
             package  TYPE tadir-devclass,
             system   TYPE tadir-srcsystem,
             genflag  TYPE tadir-genflag,
           END OF ty_program_s,

           ty_text_pool_t TYPE STANDARD TABLE OF textpool WITH DEFAULT KEY,

           ty_fields_t    TYPE STANDARD TABLE OF rsel_paras WITH DEFAULT KEY.

    METHODS _get_program
      IMPORTING
        i_program_name TYPE programm
      EXPORTING
        e_s_program    TYPE ty_program_s
        e_error        TYPE string.

    "Checks if the program can be changed and locks its text elements. Without error, call _unlock at the end
    METHODS _start_change
      IMPORTING
        i_program_name      TYPE programm
        i_transport_request TYPE yde_aai_fc_transport_request
      EXPORTING
        e_s_program         TYPE ty_program_s
        e_transport_request TYPE trkorr
        e_error             TYPE string.

    METHODS _unlock
      IMPORTING
        i_program_name TYPE programm.

    METHODS _has_inactive_version
      IMPORTING
                i_program_name    TYPE programm
      RETURNING VALUE(r_inactive) TYPE abap_bool.

    METHODS _get_selection_fields
      IMPORTING
        i_program_name TYPE programm
      EXPORTING
        e_t_fields     TYPE ty_fields_t
        e_error        TYPE string.

    "Determines if a key is a text symbol (I) or a selection text (S)
    METHODS _get_kind
      IMPORTING
        i_key         TYPE textpoolky
        i_t_text_pool TYPE ty_text_pool_t
        i_t_fields    TYPE ty_fields_t OPTIONAL
      EXPORTING
        e_kind        TYPE textpool-id
        e_error       TYPE string.

    METHODS _check_text
      IMPORTING
                i_kind         TYPE textpool-id
                i_text         TYPE textpooltx
      RETURNING VALUE(r_error) TYPE string.

    METHODS _set_text
      IMPORTING
        i_text        TYPE textpooltx
      CHANGING
        ch_s_textpool TYPE textpool.

    "Records the change in the transport request and then saves the text elements
    METHODS _save
      IMPORTING
        i_s_program         TYPE ty_program_s
        i_language          TYPE spras
        i_transport_request TYPE trkorr
        i_t_text_pool       TYPE ty_text_pool_t
      EXPORTING
        e_note              TYPE string
        e_error             TYPE string.

    METHODS _record
      IMPORTING
        i_s_program         TYPE ty_program_s
        i_transport_request TYPE trkorr
      EXPORTING
        e_note              TYPE string
        e_error             TYPE string.

    METHODS _record_translation
      IMPORTING
                i_s_program         TYPE ty_program_s
                i_language          TYPE spras
                i_transport_request TYPE trkorr
      RETURNING VALUE(r_error)      TYPE string.

    METHODS _get_cts_messages
      IMPORTING
                i_t_messages      TYPE cts_messages
      RETURNING VALUE(r_messages) TYPE string.

    METHODS _list_errors
      IMPORTING
                i_t_errors    TYPE string_table
      RETURNING VALUE(r_list) TYPE string.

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



CLASS ycl_aai_fc_text_pool_tools IMPLEMENTATION.

  METHOD create.

    DATA: lt_text_pool TYPE ty_text_pool_t,
          lt_created   TYPE string_table,
          lt_errors    TYPE string_table.

    DATA ls_new TYPE textpool.

    DATA l_key TYPE textpoolky.

    CLEAR r_response.

    IF i_t_text_elements IS INITIAL.
      r_response = |No text symbols were created. The list of texts is empty.|.
      RETURN.
    ENDIF.

    me->_start_change(
      EXPORTING
        i_program_name      = i_program_name
        i_transport_request = i_transport_request
      IMPORTING
        e_s_program         = DATA(ls_program)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF i_language IS NOT INITIAL AND me->_determine_language( i_language ) <> ls_program-language.
      me->_unlock( ls_program-name ).
      r_response = |No text symbols were created. They can only be created in the original language { me->_get_iso_code( ls_program-language ) }. Use the translation for other languages.|.
      RETURN.
    ENDIF.

    READ TEXTPOOL ls_program-name INTO lt_text_pool LANGUAGE ls_program-language STATE 'A'.

    LOOP AT i_t_text_elements ASSIGNING FIELD-SYMBOL(<ls_text_element>).

      l_key = condense( to_upper( <ls_text_element>-key ) ).

      IF NOT matches( val = l_key regex = '[A-Z0-9_]{3}' ) OR l_key = '___'.
        APPEND |{ l_key }: the key of a text symbol has exactly 3 characters (letters, digits or underscores). To set the text of a selection field, use the update.| TO lt_errors.
        CONTINUE.
      ENDIF.

      IF line_exists( lt_text_pool[ id = mc_symbol key = l_key ] ).
        APPEND |{ l_key }: the text symbol already exists. Use the update to change it.| TO lt_errors.
        CONTINUE.
      ENDIF.

      DATA(l_error) = me->_check_text( i_kind = mc_symbol
                                       i_text = <ls_text_element>-text ).

      IF l_error IS NOT INITIAL.
        APPEND |{ l_key }: { l_error }| TO lt_errors.
        CONTINUE.
      ENDIF.

      CLEAR ls_new.

      ls_new-id = mc_symbol.
      ls_new-key = l_key.

      me->_set_text(
        EXPORTING
          i_text        = <ls_text_element>-text
        CHANGING
          ch_s_textpool = ls_new
      ).

      APPEND ls_new TO lt_text_pool.

      APPEND |{ l_key }| TO lt_created.

    ENDLOOP.

    IF lt_created IS INITIAL.
      me->_unlock( ls_program-name ).
      r_response = |No text symbols were created in program { ls_program-name }.{ me->_list_errors( lt_errors ) }|.
      RETURN.
    ENDIF.

    me->_save(
      EXPORTING
        i_s_program         = ls_program
        i_language          = ls_program-language
        i_transport_request = l_transport_request
        i_t_text_pool       = lt_text_pool
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = l_error
    ).

    me->_unlock( ls_program-name ).

    IF l_error IS NOT INITIAL.
      r_response = |No text symbols were created in program { ls_program-name }. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Text symbols created in program { ls_program-name }, language { me->_get_iso_code( ls_program-language ) }: |
              && |{ concat_lines_of( table = lt_created sep = `, ` ) }.{ l_note }{ me->_list_errors( lt_errors ) }|.

  ENDMETHOD.

  METHOD read.

    DATA: lt_text_pool TYPE ty_text_pool_t,
          lt_original  TYPE ty_text_pool_t,
          lt_symbols   TYPE string_table,
          lt_texts     TYPE string_table,
          lt_iso_codes TYPE string_table.

    DATA ls_text TYPE textpool.

    CLEAR r_response.

    me->_get_program(
      EXPORTING
        i_program_name = i_program_name
      IMPORTING
        e_s_program    = DATA(ls_program)
        e_error        = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                    = 'SHOW'
        object                  = ls_program-name
        object_class            = 'TEXT'
        suppress_language_check = abap_true
      EXCEPTIONS
        OTHERS                  = 1.

    IF sy-subrc <> 0.
      r_response = |The text elements of program { ls_program-name } cannot be read. { me->_get_message( ) }|.
      RETURN.
    ENDIF.

    DATA(l_language) = ls_program-language.

    IF i_language IS NOT INITIAL.

      l_language = me->_determine_language( i_language ).

      IF l_language IS INITIAL.
        r_response = |The language { i_language } is unknown.|.
        RETURN.
      ENDIF.

    ENDIF.

    READ TEXTPOOL ls_program-name INTO lt_text_pool LANGUAGE l_language STATE 'A'.

    READ TEXTPOOL ls_program-name INTO lt_original LANGUAGE ls_program-language STATE 'A'.

    "In the original language, show also the selection fields without text
    IF l_language = ls_program-language.

      me->_get_selection_fields(
        EXPORTING
          i_program_name = ls_program-name
        IMPORTING
          e_t_fields     = DATA(lt_fields)
          e_error        = DATA(l_fields_error)
      ).

    ENDIF.

    SORT lt_text_pool BY id key.

    SORT lt_original BY id key.

    LOOP AT lt_text_pool INTO ls_text WHERE id = mc_symbol OR id = mc_selection.

      IF ls_text-id = mc_symbol.
        APPEND | - { ls_text-key }: { ls_text-entry } (reserved length { ls_text-length })| TO lt_symbols.
      ELSEIF ls_text-entry(1) = mc_dictionary.
        APPEND | - { ls_text-key }: (text from the ABAP Dictionary)| TO lt_texts.
      ELSE.
        APPEND | - { ls_text-key }: { ls_text-entry+8 }| TO lt_texts.
      ENDIF.

    ENDLOOP.

    LOOP AT lt_fields ASSIGNING FIELD-SYMBOL(<ls_field>).

      IF NOT line_exists( lt_text_pool[ id = mc_selection key = <ls_field>-name ] ).
        APPEND | - { <ls_field>-name }: (no text)| TO lt_texts.
      ENDIF.

    ENDLOOP.

    IF l_language <> ls_program-language.

      LOOP AT lt_original INTO ls_text WHERE id = mc_symbol OR id = mc_selection.

        IF line_exists( lt_text_pool[ id = ls_text-id key = ls_text-key ] ).
          CONTINUE.
        ENDIF.

        IF ls_text-id = mc_symbol.
          APPEND | - { ls_text-key }: (not translated)| TO lt_symbols.
        ELSE.
          APPEND | - { ls_text-key }: (not translated)| TO lt_texts.
        ENDIF.

      ENDLOOP.

    ENDIF.

    SELECT language
      FROM repotext
      WHERE progname = @ls_program-name
        AND r3state = 'A'
      ORDER BY language
      INTO TABLE @DATA(lt_languages).

    LOOP AT lt_languages ASSIGNING FIELD-SYMBOL(<ls_language>).
      APPEND me->_get_iso_code( <ls_language>-language ) TO lt_iso_codes.
    ENDLOOP.

    r_response = |Program: { ls_program-name }{ mc_newline }|
              && |Language: { me->_get_iso_code( l_language ) }{ mc_newline }|
              && |Original language: { me->_get_iso_code( ls_program-language ) }{ mc_newline }|
              && |Available languages: { concat_lines_of( table = lt_iso_codes sep = `, ` ) }{ mc_newline }|
              && |Text symbols:{ mc_newline }|
              && |{ COND string( WHEN lt_symbols IS INITIAL THEN ` (none)` ELSE concat_lines_of( table = lt_symbols sep = mc_newline ) ) }{ mc_newline }|
              && |Selection texts:{ mc_newline }|
              && |{ COND string( WHEN lt_texts IS INITIAL THEN ` (none)` ELSE concat_lines_of( table = lt_texts sep = mc_newline ) ) }|.

    IF l_fields_error IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Note: { l_fields_error }|.
    ENDIF.

    IF me->_has_inactive_version( ls_program-name ) = abap_true.
      r_response = |{ r_response }{ mc_newline }Note: there is an inactive version of the text elements. The active version is shown.|.
    ENDIF.

  ENDMETHOD.

  METHOD update.

    DATA: lt_text_pool TYPE ty_text_pool_t,
          lt_updated   TYPE string_table,
          lt_errors    TYPE string_table.

    DATA ls_new TYPE textpool.

    DATA l_key TYPE textpoolky.

    CLEAR r_response.

    IF i_t_text_elements IS INITIAL.
      r_response = |No text elements were updated. The list of texts is empty.|.
      RETURN.
    ENDIF.

    me->_start_change(
      EXPORTING
        i_program_name      = i_program_name
        i_transport_request = i_transport_request
      IMPORTING
        e_s_program         = DATA(ls_program)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF i_language IS NOT INITIAL AND me->_determine_language( i_language ) <> ls_program-language.
      me->_unlock( ls_program-name ).
      r_response = |No text elements were updated. The update changes only the original language { me->_get_iso_code( ls_program-language ) }. Use the translation for other languages.|.
      RETURN.
    ENDIF.

    READ TEXTPOOL ls_program-name INTO lt_text_pool LANGUAGE ls_program-language STATE 'A'.

    me->_get_selection_fields(
      EXPORTING
        i_program_name = ls_program-name
      IMPORTING
        e_t_fields     = DATA(lt_fields)
        e_error        = DATA(l_fields_error)
    ).

    LOOP AT i_t_text_elements ASSIGNING FIELD-SYMBOL(<ls_text_element>).

      l_key = condense( to_upper( <ls_text_element>-key ) ).

      me->_get_kind(
        EXPORTING
          i_key         = l_key
          i_t_text_pool = lt_text_pool
          i_t_fields    = lt_fields
        IMPORTING
          e_kind        = DATA(l_kind)
          e_error       = DATA(l_error)
      ).

      IF l_error IS NOT INITIAL AND l_fields_error IS NOT INITIAL.
        l_error = |there is no text symbol with this key, and { l_fields_error }|.
      ENDIF.

      IF l_error IS NOT INITIAL.
        APPEND |{ l_key }: { l_error }| TO lt_errors.
        CONTINUE.
      ENDIF.

      "A selection text can remain in the text pool after its field was removed from the program
      IF l_kind = mc_selection AND NOT line_exists( lt_fields[ name = l_key ] ).
        APPEND |{ l_key }: { COND string( WHEN l_fields_error IS INITIAL
                                          THEN `the active version of the program has no such field on the selection screen.`
                                          ELSE l_fields_error ) }| TO lt_errors.
        CONTINUE.
      ENDIF.

      l_error = me->_check_text( i_kind = l_kind
                                 i_text = <ls_text_element>-text ).

      IF l_error IS NOT INITIAL.
        APPEND |{ l_key }: { l_error }| TO lt_errors.
        CONTINUE.
      ENDIF.

      READ TABLE lt_text_pool
        WITH KEY id = l_kind key = l_key
        ASSIGNING FIELD-SYMBOL(<ls_text_pool>).

      IF sy-subrc <> 0.

        "SAP does not store selection texts until they are maintained for the first time
        CLEAR ls_new.

        ls_new-id = l_kind.
        ls_new-key = l_key.

        APPEND ls_new TO lt_text_pool ASSIGNING <ls_text_pool>.

      ELSEIF l_kind = mc_selection AND <ls_text_pool>-entry(1) = mc_dictionary.

        APPEND |{ l_key }: the text comes from the ABAP Dictionary. Change the data element instead.| TO lt_errors.
        CONTINUE.

      ENDIF.

      me->_set_text(
        EXPORTING
          i_text        = <ls_text_element>-text
        CHANGING
          ch_s_textpool = <ls_text_pool>
      ).

      APPEND |{ l_key }| TO lt_updated.

    ENDLOOP.

    IF lt_updated IS INITIAL.
      me->_unlock( ls_program-name ).
      r_response = |No text elements were updated in program { ls_program-name }.{ me->_list_errors( lt_errors ) }|.
      RETURN.
    ENDIF.

    me->_save(
      EXPORTING
        i_s_program         = ls_program
        i_language          = ls_program-language
        i_transport_request = l_transport_request
        i_t_text_pool       = lt_text_pool
      IMPORTING
        e_note              = DATA(l_note)
        e_error             = l_error
    ).

    me->_unlock( ls_program-name ).

    IF l_error IS NOT INITIAL.
      r_response = |No text elements were updated in program { ls_program-name }. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Text elements updated in program { ls_program-name }, language { me->_get_iso_code( ls_program-language ) }: |
              && |{ concat_lines_of( table = lt_updated sep = `, ` ) }.{ l_note }{ me->_list_errors( lt_errors ) }|.

  ENDMETHOD.

  METHOD delete.

    DATA lt_text_pool TYPE ty_text_pool_t.

    DATA l_key TYPE textpoolky.

    CLEAR r_response.

    l_key = condense( to_upper( i_text_element_key ) ).

    IF l_key IS INITIAL.
      r_response = |No text element was deleted. The key is missing.|.
      RETURN.
    ENDIF.

    me->_start_change(
      EXPORTING
        i_program_name      = i_program_name
        i_transport_request = i_transport_request
      IMPORTING
        e_s_program         = DATA(ls_program)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(l_language) = ls_program-language.

    IF i_language IS NOT INITIAL.

      l_language = me->_determine_language( i_language ).

      IF l_language IS INITIAL.
        me->_unlock( ls_program-name ).
        r_response = |No text element was deleted. The language { i_language } is unknown.|.
        RETURN.
      ENDIF.

    ENDIF.

    READ TEXTPOOL ls_program-name INTO lt_text_pool LANGUAGE l_language STATE 'A'.

    "Titles and list headings are not deleted. List headings can have the same key as text symbols
    me->_get_kind(
      EXPORTING
        i_key         = l_key
        i_t_text_pool = lt_text_pool
      IMPORTING
        e_kind        = DATA(l_kind)
        e_error       = DATA(l_error)
    ).

    IF l_error IS INITIAL.

      DELETE lt_text_pool WHERE id = l_kind AND key = l_key.

      me->_save(
        EXPORTING
          i_s_program         = ls_program
          i_language          = l_language
          i_transport_request = l_transport_request
          i_t_text_pool       = lt_text_pool
        IMPORTING
          e_note              = DATA(l_note)
          e_error             = l_error
      ).

    ENDIF.

    me->_unlock( ls_program-name ).

    IF l_error IS NOT INITIAL.
      r_response = |Text element { l_key } of program { ls_program-name } was not deleted in language { me->_get_iso_code( l_language ) }: { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Text element { l_key } of program { ls_program-name } deleted in language { me->_get_iso_code( l_language ) }.{ l_note }|.

  ENDMETHOD.

  METHOD translate.

    DATA: lt_original   TYPE ty_text_pool_t,
          lt_target     TYPE ty_text_pool_t,
          lt_translated TYPE string_table,
          lt_missing    TYPE string_table,
          lt_errors     TYPE string_table.

    DATA l_key TYPE textpoolky.

    CLEAR r_response.

    IF i_t_text_elements IS INITIAL.
      r_response = |No text elements were translated. The list of texts is empty.|.
      RETURN.
    ENDIF.

    DATA(l_language) = me->_determine_language( i_language ).

    IF l_language IS INITIAL.
      r_response = |No text elements were translated. The language { i_language } is unknown.|.
      RETURN.
    ENDIF.

    me->_start_change(
      EXPORTING
        i_program_name      = i_program_name
        i_transport_request = i_transport_request
      IMPORTING
        e_s_program         = DATA(ls_program)
        e_transport_request = DATA(l_transport_request)
        e_error             = r_response
    ).

    IF r_response IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF l_language = ls_program-language.
      me->_unlock( ls_program-name ).
      r_response = |No text elements were translated. The target language is the original language of program { ls_program-name }. Update the text elements instead.|.
      RETURN.
    ENDIF.

    READ TEXTPOOL ls_program-name INTO lt_original LANGUAGE ls_program-language STATE 'A'.

    READ TEXTPOOL ls_program-name INTO lt_target LANGUAGE l_language STATE 'A'.

    LOOP AT i_t_text_elements ASSIGNING FIELD-SYMBOL(<ls_text_element>).

      l_key = condense( to_upper( <ls_text_element>-key ) ).

      me->_get_kind(
        EXPORTING
          i_key         = l_key
          i_t_text_pool = lt_original
        IMPORTING
          e_kind        = DATA(l_kind)
          e_error       = DATA(l_error)
      ).

      IF l_error IS NOT INITIAL.
        APPEND |{ l_key }: { l_error }| TO lt_errors.
        CONTINUE.
      ENDIF.

      DATA(ls_original) = lt_original[ id = l_kind key = l_key ].

      IF l_kind = mc_selection AND ls_original-entry(1) = mc_dictionary.
        APPEND |{ l_key }: the text comes from the ABAP Dictionary. Translate the data element instead.| TO lt_errors.
        CONTINUE.
      ENDIF.

      l_error = me->_check_text( i_kind = l_kind
                                 i_text = <ls_text_element>-text ).

      IF l_error IS NOT INITIAL.
        APPEND |{ l_key }: { l_error }| TO lt_errors.
        CONTINUE.
      ENDIF.

      READ TABLE lt_target
        WITH KEY id = l_kind key = l_key
        ASSIGNING FIELD-SYMBOL(<ls_target>).

      IF sy-subrc <> 0.
        APPEND ls_original TO lt_target ASSIGNING <ls_target>.
      ENDIF.

      "The reference to the ABAP Dictionary and the reserved length are the ones of the original text
      <ls_target> = ls_original.

      me->_set_text(
        EXPORTING
          i_text        = <ls_text_element>-text
        CHANGING
          ch_s_textpool = <ls_target>
      ).

      APPEND |{ l_key }| TO lt_translated.

    ENDLOOP.

    IF lt_translated IS INITIAL.
      me->_unlock( ls_program-name ).
      r_response = |No text elements were translated in program { ls_program-name }.{ me->_list_errors( lt_errors ) }|.
      RETURN.
    ENDIF.

    LOOP AT lt_original INTO ls_original WHERE id = mc_symbol OR id = mc_selection.

      IF line_exists( lt_target[ id = ls_original-id key = ls_original-key ] ).
        CONTINUE.
      ENDIF.

      "References to the ABAP Dictionary need no translation, but they must exist in each language
      IF ls_original-id = mc_selection AND ls_original-entry(1) = mc_dictionary.
        APPEND ls_original TO lt_target.
      ELSE.
        APPEND |{ ls_original-key }| TO lt_missing.
      ENDIF.

    ENDLOOP.

    me->_save(
      EXPORTING
        i_s_program         = ls_program
        i_language          = l_language
        i_transport_request = l_transport_request
        i_t_text_pool       = lt_target
      IMPORTING
        e_error             = l_error
    ).

    me->_unlock( ls_program-name ).

    IF l_error IS NOT INITIAL.
      r_response = |No text elements were translated in program { ls_program-name }. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Text elements of program { ls_program-name } translated to language { me->_get_iso_code( l_language ) }: |
              && |{ concat_lines_of( table = lt_translated sep = `, ` ) }.{ me->_list_errors( lt_errors ) }|.

    IF lt_missing IS NOT INITIAL.
      r_response = |{ r_response }{ mc_newline }Still not translated to { me->_get_iso_code( l_language ) }: { concat_lines_of( table = lt_missing sep = `, ` ) }.|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_program.

    CLEAR: e_s_program, e_error.

    DATA(l_program_name) = i_program_name.

    l_program_name = condense( to_upper( l_program_name ) ).

    SELECT SINGLE devclass, masterlang, srcsystem, genflag
      FROM tadir
      WHERE pgmid = @mc_pgmid
        AND object = @mc_object
        AND obj_name = @l_program_name
        AND delflag = @space
      INTO @DATA(ls_tadir).

    IF sy-subrc <> 0.
      e_error = |Program { l_program_name } not found. Only programs are supported, not classes or function groups.|.
      RETURN.
    ENDIF.

    "Includes and type groups have the same object type as programs (R3TR PROG), but no text elements
    SELECT SINGLE subc
      FROM trdir
      WHERE name = @l_program_name
      INTO @DATA(l_type).

    IF sy-subrc = 0 AND ( l_type = 'I' OR l_type = 'T' ).
      e_error = |{ l_program_name } is an include. The text elements belong to the main program.|.
      RETURN.
    ENDIF.

    e_s_program-name = l_program_name.
    e_s_program-language = ls_tadir-masterlang.
    e_s_program-package = ls_tadir-devclass.
    e_s_program-system = ls_tadir-srcsystem.
    e_s_program-genflag = ls_tadir-genflag.

  ENDMETHOD.

  METHOD _start_change.

    CLEAR: e_s_program, e_transport_request, e_error.

    me->_get_program(
      EXPORTING
        i_program_name = i_program_name
      IMPORTING
        e_s_program    = e_s_program
        e_error        = e_error
    ).

    IF e_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    "Objects outside the customer namespaces are never changed
    IF e_s_program-name(1) <> 'Z' AND e_s_program-name(1) <> 'Y'.
      e_error = |The text elements of program { e_s_program-name } cannot be changed. Only programs in the customer namespaces Z* and Y* are supported.|.
      RETURN.
    ENDIF.

    IF e_s_program-system = 'SAP'.
      e_error = |The text elements of program { e_s_program-name } cannot be changed. It would be a modification of an SAP object.|.
      RETURN.
    ENDIF.

    IF e_s_program-genflag IS NOT INITIAL.
      e_error = |The text elements of program { e_s_program-name } cannot be changed. Generated programs are not supported. The change must be done manually by the ABAP developer.|.
      RETURN.
    ENDIF.

    e_transport_request = condense( to_upper( i_transport_request ) ).

    IF NEW ycl_aai_fc_cts_api( )->is_valid( e_transport_request ) = abap_false.
      e_error = |The transport request { e_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    "Checks the authorization (S_DEVELOP) and locks the text elements
    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode                           = 'MODIFY'
        object                         = e_s_program-name
        object_class                   = 'TEXT'
        suppress_corr_check            = abap_true
        suppress_corr_check_altogether = abap_true
        suppress_language_check        = abap_true
      EXCEPTIONS
        OTHERS                         = 1.

    IF sy-subrc <> 0.
      e_error = |The text elements of program { e_s_program-name } cannot be changed. { me->_get_message( ) }|.
      RETURN.
    ENDIF.

    "The texts are saved as active. A later activation of the inactive version would overwrite them
    IF me->_has_inactive_version( e_s_program-name ) = abap_true.
      me->_unlock( e_s_program-name ).
      e_error = |The text elements of program { e_s_program-name } cannot be changed. There is an inactive version of them. Activate the program first.|.
    ENDIF.

  ENDMETHOD.

  METHOD _unlock.

    CALL FUNCTION 'RS_ACCESS_PERMISSION'
      EXPORTING
        mode         = 'FREE'
        object       = i_program_name
        object_class = 'TEXT'
      EXCEPTIONS
        OTHERS       = 0.

  ENDMETHOD.

  METHOD _has_inactive_version.

    SELECT SINGLE @abap_true
      FROM dwinactiv
      WHERE object = @mc_object_text
        AND obj_name = @i_program_name
      INTO @r_inactive.                                 "#EC CI_NOORDER

  ENDMETHOD.

  METHOD _get_selection_fields.

    CLEAR: e_t_fields, e_error.

    CALL FUNCTION 'SELOPTS_AND_PARAMS'
      EXPORTING
        program              = i_program_name
      TABLES
        selpars              = e_t_fields
      EXCEPTIONS
        program_non_existent = 1
        subroutine_pool      = 2
        load_problems        = 3
        OTHERS               = 4.

    IF sy-subrc = 1 OR sy-subrc > 2.
      CLEAR e_t_fields.
      e_error = |the fields of the selection screen could not be determined. Check if the program is active and has no syntax errors.|.
      RETURN.
    ENDIF.

    "Fields that are not displayed have no text. The texts of logical databases are not part of the program
    DELETE e_t_fields WHERE no_display IS NOT INITIAL OR db IS NOT INITIAL.

  ENDMETHOD.

  METHOD _get_kind.

    CLEAR: e_kind, e_error.

    IF i_key IS INITIAL.
      e_error = |the key is missing.|.
      RETURN.
    ENDIF.

    DATA(l_is_symbol) = xsdbool( line_exists( i_t_text_pool[ id = mc_symbol key = i_key ] ) ).

    DATA(l_is_selection) = xsdbool( line_exists( i_t_text_pool[ id = mc_selection key = i_key ] )
                                 OR line_exists( i_t_fields[ name = i_key ] ) ).

    IF l_is_symbol = abap_true AND l_is_selection = abap_true.
      e_error = |there is a text symbol and a selection field with this key. The change must be done manually by the ABAP developer.|.
    ELSEIF l_is_symbol = abap_true.
      e_kind = mc_symbol.
    ELSEIF l_is_selection = abap_true.
      e_kind = mc_selection.
    ELSEIF i_t_fields IS SUPPLIED.
      e_error = |there is no text symbol with this key, and the active version of the program has no such field on the selection screen.|.
    ELSE.
      e_error = |there is no text symbol or selection text with this key.|.
    ENDIF.

  ENDMETHOD.

  METHOD _check_text.

    CLEAR r_error.

    IF i_text IS INITIAL.
      r_error = |the text is missing.|.
      RETURN.
    ENDIF.

    DATA(l_max_length) = COND i( WHEN i_kind = mc_selection
                                 THEN mc_max_length_selection
                                 ELSE mc_max_length_symbol ).

    IF strlen( i_text ) > l_max_length.
      r_error = |the text is too long ({ strlen( i_text ) } characters). Maximum: { l_max_length } characters.|.
    ENDIF.

  ENDMETHOD.

  METHOD _set_text.

    IF ch_s_textpool-id = mc_selection.

      "The first 8 characters are reserved for the reference to the ABAP Dictionary
      ch_s_textpool-entry+8 = i_text.

      ch_s_textpool-length = nmax( val1 = ch_s_textpool-length
                                   val2 = strlen( ch_s_textpool-entry ) ).

      RETURN.

    ENDIF.

    ch_s_textpool-entry = i_text.

    DATA(l_length) = strlen( i_text ).

    IF ch_s_textpool-length >= l_length.
      RETURN.
    ENDIF.

    "Same reserve for translations as in the text element maintenance of SAP
    ch_s_textpool-length = nmin( val1 = COND i( WHEN l_length < 20 THEN l_length + 10 ELSE l_length * 2 )
                                 val2 = mc_max_length_symbol ).

  ENDMETHOD.

  METHOD _save.

    DATA ls_title TYPE textpool.

    CLEAR: e_note, e_error.

    DATA(lt_text_pool) = i_t_text_pool.

    "As in the text element maintenance of SAP, the text pool always contains the title of the program
    IF NOT line_exists( lt_text_pool[ id = mc_title ] ).

      SELECT SINGLE text
        FROM trdirt
        WHERE name = @i_s_program-name
          AND sprsl = @i_language
        INTO @DATA(l_title).

      IF sy-subrc = 0.

        ls_title-id = mc_title.
        ls_title-entry = l_title.
        ls_title-length = strlen( l_title ).

        APPEND ls_title TO lt_text_pool.

      ENDIF.

    ENDIF.

    SORT lt_text_pool BY id key.

    "The texts are only saved if the change can be transported
    IF i_language = i_s_program-language.

      me->_record(
        EXPORTING
          i_s_program         = i_s_program
          i_transport_request = i_transport_request
        IMPORTING
          e_note              = e_note
          e_error             = e_error
      ).

    ELSE.

      e_error = me->_record_translation( i_s_program         = i_s_program
                                         i_language          = i_language
                                         i_transport_request = i_transport_request ).

    ENDIF.

    IF e_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    INSERT TEXTPOOL i_s_program-name FROM lt_text_pool LANGUAGE i_language STATE 'A'.

    IF sy-subrc <> 0.
      e_error = |An error occurred while saving the text elements.|.
    ENDIF.

  ENDMETHOD.

  METHOD _record.

    DATA: ls_entry        TYPE cts_recording_entry,
          lt_entries      TYPE cts_recording_entries,
          ls_check_result TYPE cts_check_result,
          lt_messages     TYPE cts_messages.

    DATA l_result TYPE cts_result.

    CLEAR: e_note, e_error.

    ls_entry-object_entry-object_key-pgmid = 'LIMU'.
    ls_entry-object_entry-object_key-object = mc_object_text.
    ls_entry-object_entry-object_key-obj_name = i_s_program-name.
    ls_entry-operation = 'I'.
    ls_entry-author = sy-uname.
    ls_entry-devclass = i_s_program-package.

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

    "Nothing is recorded for local packages, or if the object is already in a modifiable request
    IF ls_check_result-recording = abap_true.

      CLEAR lt_messages.

      CALL FUNCTION 'CTS_WBO_API_INSERT_OBJECTS'
        EXPORTING
          recording_entries    = lt_entries
          trkorr               = i_transport_request
          no_explicit_dbcommit = abap_true
        IMPORTING
          result               = l_result
          messages             = lt_messages.

      IF l_result <> 'S'.
        e_error = |It was not possible to add the change to the transport request { i_transport_request }. { me->_get_cts_messages( lt_messages ) }|.
        RETURN.
      ENDIF.

    ENDIF.

    "The number can be a request or one of its tasks
    SELECT SINGLE strkorr
      FROM e070
      WHERE trkorr = @i_transport_request
      INTO @DATA(l_request).

    IF l_request IS INITIAL.
      l_request = i_transport_request.
    ENDIF.

    "If the object is already locked in another request, the change belongs to that request
    SELECT a~trkorr, b~strkorr
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      WHERE ( ( a~pgmid = @mc_pgmid AND a~object = @mc_object )
           OR ( a~pgmid = 'LIMU' AND a~object = @mc_object_text ) )
        AND a~obj_name = @i_s_program-name
        AND a~lockflag = 'X'
        AND b~trstatus IN ( 'D', 'L' )
      INTO TABLE @DATA(lt_locks).

    LOOP AT lt_locks ASSIGNING FIELD-SYMBOL(<ls_lock>).

      IF <ls_lock>-strkorr IS INITIAL.
        <ls_lock>-strkorr = <ls_lock>-trkorr.
      ENDIF.

      IF <ls_lock>-strkorr <> l_request.
        e_note = |{ mc_newline }The change was recorded in the transport request { <ls_lock>-strkorr }, where the object is locked.|.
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
      WHERE devclass = @i_s_program-package
      INTO @DATA(l_recording).

    IF l_recording IS INITIAL.
      RETURN.
    ENDIF.

    lt_e071 = VALUE #( ( trkorr = i_transport_request
                         pgmid = 'LANG'
                         object = mc_object_text
                         obj_name = i_s_program-name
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
      r_error = |It was not possible to add the translation to the transport request { i_transport_request }. { l_error }|.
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

  METHOD _list_errors.

    CLEAR r_list.

    IF i_t_errors IS INITIAL.
      RETURN.
    ENDIF.

    r_list = |{ mc_newline }Refused:|.

    LOOP AT i_t_errors INTO DATA(l_error).
      r_list = |{ r_list }{ mc_newline } - { l_error }|.
    ENDLOOP.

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

