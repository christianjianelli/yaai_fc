CLASS ycl_aai_fc_version_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_program         TYPE string VALUE 'PROG' ##NO_TEXT,
               mc_class           TYPE string VALUE 'CLAS' ##NO_TEXT,
               mc_interface       TYPE string VALUE 'INTF' ##NO_TEXT,
               mc_function_module TYPE string VALUE 'FUNC' ##NO_TEXT,
               mc_table           TYPE string VALUE 'TABL' ##NO_TEXT,
               mc_data_element    TYPE string VALUE 'DTEL' ##NO_TEXT,
               mc_domain          TYPE string VALUE 'DOMA' ##NO_TEXT,
               mc_table_type      TYPE string VALUE 'TTYP' ##NO_TEXT.

    "! Part of a database table with its own versions
    CONSTANTS mc_technical_settings TYPE string VALUE 'TECHNICAL_SETTINGS' ##NO_TEXT.

    "! List the versions of an object. Without a part, the parts of a class are listed
    METHODS list
      IMPORTING
                i_object_type     TYPE csequence
                i_object_name     TYPE csequence
                i_part            TYPE csequence OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

    "! Read the source code or the definition (dictionary objects) of a version: a version number, ACTIVE or INACTIVE
    METHODS read
      IMPORTING
                i_object_type     TYPE csequence
                i_object_name     TYPE csequence
                i_version         TYPE csequence
                i_part            TYPE csequence OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS: mc_versno_active   TYPE vrsd-versno VALUE '99998',
               mc_versno_inactive TYPE vrsd-versno VALUE '99999'.

    TYPES: BEGIN OF ty_part_s,
             objtype TYPE vrsd-objtype,
             objname TYPE vrsd-objname,
             name    TYPE string,
             deleted TYPE abap_bool,
           END OF ty_part_s,

           ty_part_t TYPE STANDARD TABLE OF ty_part_s WITH DEFAULT KEY,

           BEGIN OF ty_version_s,
             versno  TYPE vrsd-versno,
             author  TYPE vrsd-author,
             datum   TYPE vrsd-datum,
             zeit    TYPE vrsd-zeit,
             korrnum TYPE vrsd-korrnum,
             text    TYPE e07t-as4text,
           END OF ty_version_s,

           ty_version_t TYPE STANDARD TABLE OF ty_version_s WITH DEFAULT KEY,

           ty_source_t  TYPE STANDARD TABLE OF abaptxt255 WITH DEFAULT KEY.

    METHODS _is_authorized
      IMPORTING
                i_objtype           TYPE vrsd-objtype
                i_objname           TYPE vrsd-objname
      RETURNING VALUE(r_authorized) TYPE abap_bool.

    METHODS _resolve
      IMPORTING
        i_object_type TYPE string
        i_object_name TYPE string
        i_part        TYPE string
      EXPORTING
        e_error       TYPE string
        e_s_part      TYPE ty_part_s.

    METHODS _get_program_part
      IMPORTING
                i_program       TYPE string
      RETURNING VALUE(r_s_part) TYPE ty_part_s.

    METHODS _get_class_parts
      IMPORTING
                i_class_name     TYPE string
      RETURNING VALUE(r_t_parts) TYPE ty_part_t.

    METHODS _get_class_part_name
      IMPORTING
                i_objtype     TYPE vrsd-objtype
                i_objname     TYPE vrsd-objname
      RETURNING VALUE(r_name) TYPE string.

    METHODS _list_class_parts
      IMPORTING
                i_class_name      TYPE string
      RETURNING VALUE(r_response) TYPE string.

    METHODS _get_versions
      IMPORTING
                i_s_part            TYPE ty_part_s
      RETURNING VALUE(r_t_versions) TYPE ty_version_t.

    METHODS _get_version_label
      IMPORTING
                i_versno       TYPE vrsd-versno
      RETURNING VALUE(r_label) TYPE string.

    METHODS _get_source
      IMPORTING
        i_s_part   TYPE ty_part_s
        i_versno   TYPE vrsd-versno
      EXPORTING
        e_error    TYPE string
        e_t_source TYPE ty_source_t.

    METHODS _get_function_source
      IMPORTING
        i_s_part   TYPE ty_part_s
        i_versno   TYPE vrsd-versno
      EXPORTING
        e_error    TYPE string
        e_t_source TYPE ty_source_t.

    METHODS _is_dictionary_part
      IMPORTING
                i_objtype              TYPE vrsd-objtype
      RETURNING VALUE(r_is_dictionary) TYPE abap_bool.

    "! Definition of a dictionary object as text, one line per property, field or value
    METHODS _get_definition
      IMPORTING
        i_s_part  TYPE ty_part_s
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    METHODS _get_table
      IMPORTING
        i_objname TYPE vrsd-objname
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    METHODS _get_technical_settings
      IMPORTING
        i_objname TYPE vrsd-objname
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    METHODS _get_data_element
      IMPORTING
        i_objname TYPE vrsd-objname
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    METHODS _get_domain
      IMPORTING
        i_objname TYPE vrsd-objname
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    METHODS _get_table_type
      IMPORTING
        i_objname TYPE vrsd-objname
        i_versno  TYPE vrsd-versno
      EXPORTING
        e_error   TYPE string
        e_t_lines TYPE string_table.

    "! Add a property. Initial values are left out
    METHODS _add_property
      IMPORTING
        i_label   TYPE string
        i_value   TYPE any
      CHANGING
        c_t_lines TYPE string_table.

    METHODS _get_type_text
      IMPORTING
                i_datatype    TYPE csequence
                i_length      TYPE any
                i_decimals    TYPE any
      RETURNING VALUE(r_text) TYPE string.

    METHODS _get_message
      RETURNING VALUE(r_message) TYPE string.

ENDCLASS.



CLASS ycl_aai_fc_version_tools IMPLEMENTATION.

  METHOD list.

    CLEAR r_response.

    DATA(l_object_type) = to_upper( condense( i_object_type ) ).
    DATA(l_object_name) = to_upper( condense( i_object_name ) ).
    DATA(l_part) = to_upper( condense( i_part ) ).

    IF l_object_type = mc_class AND l_part IS INITIAL AND l_object_name IS NOT INITIAL.
      r_response = me->_list_class_parts( l_object_name ).
      RETURN.
    ENDIF.

    me->_resolve(
      EXPORTING
        i_object_type = l_object_type
        i_object_name = l_object_name
        i_part        = l_part
      IMPORTING
        e_error       = DATA(l_error)
        e_s_part      = DATA(ls_part)
    ).

    IF l_error IS NOT INITIAL.
      r_response = l_error.
      RETURN.
    ENDIF.

    DATA(lt_versions) = me->_get_versions( ls_part ).

    IF lt_versions IS INITIAL.
      r_response = |No versions found for { condense( |{ l_object_type } { l_object_name } { l_part }| ) }.|.
      RETURN.
    ENDIF.

    r_response = |Object: { l_object_type } { l_object_name }|.

    IF l_part IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Part: { ls_part-name }|.
    ENDIF.

    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.

    LOOP AT lt_versions ASSIGNING FIELD-SYMBOL(<ls_version>).

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Version: { me->_get_version_label( <ls_version>-versno ) }|.

      IF <ls_version>-datum IS NOT INITIAL.
        r_response = |{ r_response }, Date: { <ls_version>-datum DATE = ISO } { <ls_version>-zeit TIME = ISO }|.
      ENDIF.

      IF <ls_version>-author IS NOT INITIAL.
        r_response = |{ r_response }, Author: { <ls_version>-author }|.
      ENDIF.

      IF <ls_version>-korrnum IS NOT INITIAL.
        r_response = |{ r_response }, Transport request: { <ls_version>-korrnum }|.
      ENDIF.

      IF <ls_version>-text IS NOT INITIAL.
        r_response = |{ r_response } ({ <ls_version>-text })|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD read.

    DATA l_versno TYPE vrsd-versno.

    CLEAR r_response.

    DATA(l_object_type) = to_upper( condense( i_object_type ) ).
    DATA(l_object_name) = to_upper( condense( i_object_name ) ).
    DATA(l_part) = to_upper( condense( i_part ) ).
    DATA(l_version) = to_upper( condense( i_version ) ).

    CASE l_version.

      WHEN 'ACTIVE'.

        l_versno = mc_versno_active.

      WHEN 'INACTIVE'.

        l_versno = mc_versno_inactive.

      WHEN OTHERS.

        IF l_version IS INITIAL OR l_version CN '0123456789' OR strlen( l_version ) > 5.
          r_response = |Invalid version { l_version }. Use a version number, active or inactive.|.
          RETURN.
        ENDIF.

        l_versno = l_version.

    ENDCASE.

    IF l_object_type = mc_class AND l_part IS INITIAL.
      r_response = |The parts of a class have separate versions. Specify the part, e.g. PUBLIC or the name of a method.|.
      RETURN.
    ENDIF.

    me->_resolve(
      EXPORTING
        i_object_type = l_object_type
        i_object_name = l_object_name
        i_part        = l_part
      IMPORTING
        e_error       = DATA(l_error)
        e_s_part      = DATA(ls_part)
    ).

    IF l_error IS NOT INITIAL.
      r_response = l_error.
      RETURN.
    ENDIF.

    "SAP can return another version instead of an error if the requested version does not exist
    DATA(lt_versions) = me->_get_versions( ls_part ).

    READ TABLE lt_versions ASSIGNING FIELD-SYMBOL(<ls_version>) WITH KEY versno = l_versno.

    IF sy-subrc <> 0.
      r_response = |Version { me->_get_version_label( l_versno ) } of { condense( |{ l_object_type } { l_object_name } { l_part }| ) } not found.|.
      RETURN.
    ENDIF.

    DATA(l_is_dictionary) = me->_is_dictionary_part( ls_part-objtype ).

    IF l_is_dictionary = abap_true.

      me->_get_definition(
        EXPORTING
          i_s_part  = ls_part
          i_versno  = l_versno
        IMPORTING
          e_error   = l_error
          e_t_lines = DATA(lt_lines)
      ).

      DATA(l_source) = concat_lines_of( table = lt_lines sep = cl_abap_char_utilities=>newline ).

    ELSE.

      me->_get_source(
        EXPORTING
          i_s_part   = ls_part
          i_versno   = l_versno
        IMPORTING
          e_error    = l_error
          e_t_source = DATA(lt_source)
      ).

      l_source = concat_lines_of( table = lt_source sep = cl_abap_char_utilities=>newline ).

    ENDIF.

    IF l_error IS NOT INITIAL.
      r_response = |Version { me->_get_version_label( l_versno ) } of { condense( |{ l_object_type } { l_object_name } { l_part }| ) } could not be read. { l_error }|.
      RETURN.
    ENDIF.

    r_response = |Object: { l_object_type } { l_object_name }|.

    IF l_part IS NOT INITIAL.
      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Part: { ls_part-name }|.
    ENDIF.

    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Version: { me->_get_version_label( l_versno ) }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```{ COND string( WHEN l_is_dictionary = abap_true THEN `text` ELSE `abap` ) }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }{ l_source }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }```|.

  ENDMETHOD.

  METHOD _is_authorized.

    CALL FUNCTION 'SVRS_CHECK_READ_PERMISSION'
      EXPORTING
        objtype            = i_objtype
        objname            = i_objname
      EXCEPTIONS
        no_read_permission = 1
        OTHERS             = 2.

    r_authorized = xsdbool( sy-subrc = 0 ).

  ENDMETHOD.

  METHOD _resolve.

    DATA: l_auth_type TYPE vrsd-objtype,
          l_auth_name TYPE vrsd-objname.

    CLEAR: e_error, e_s_part.

    IF i_object_name IS INITIAL.
      e_error = |The object name is missing.|.
      RETURN.
    ENDIF.

    CASE i_object_type.

      WHEN mc_program.

        e_s_part = me->_get_program_part( i_object_name ).

      WHEN mc_interface OR mc_function_module.

        e_s_part-objtype = i_object_type.
        e_s_part-objname = i_object_name.

      WHEN mc_class.

        DATA(lt_parts) = me->_get_class_parts( i_object_name ).

        IF lt_parts IS INITIAL.
          e_error = |Class { i_object_name } not found.|.
          RETURN.
        ENDIF.

        READ TABLE lt_parts INTO e_s_part WITH KEY name = i_part.

        IF sy-subrc <> 0.
          e_error = |Part { i_part } of class { i_object_name } not found. List the versions without a part to see the available parts.|.
          RETURN.
        ENDIF.

        "The authorization is checked for the class, because deleted methods cannot be checked
        l_auth_type = mc_class.
        l_auth_name = i_object_name.

      WHEN mc_table.

        "Tables and structures
        CASE i_part.

          WHEN space.

            e_s_part-objtype = 'TABD'.

          WHEN mc_technical_settings.

            e_s_part-objtype = 'TABT'.
            e_s_part-name = i_part.

          WHEN OTHERS.

            e_error = |Part { i_part } is not supported for { i_object_type }. Supported part: { mc_technical_settings }.|.
            RETURN.

        ENDCASE.

        e_s_part-objname = i_object_name.

      WHEN mc_data_element.

        e_s_part-objtype = 'DTED'.
        e_s_part-objname = i_object_name.

      WHEN mc_domain.

        e_s_part-objtype = 'DOMD'.
        e_s_part-objname = i_object_name.

      WHEN mc_table_type.

        e_s_part-objtype = 'TTYD'.
        e_s_part-objname = i_object_name.

      WHEN OTHERS.

        e_error = |Object type { i_object_type } is not supported. Supported types: PROG (programs and includes), CLAS, INTF, FUNC, TABL (tables and structures), DTEL, DOMA and TTYP.|.
        RETURN.

    ENDCASE.

    IF l_auth_type IS INITIAL.
      l_auth_type = e_s_part-objtype.
      l_auth_name = e_s_part-objname.
    ENDIF.

    IF me->_is_authorized( i_objtype = l_auth_type i_objname = l_auth_name ) = abap_false.
      CLEAR e_s_part.
      e_error = |No authorization to read { i_object_type } { i_object_name }.|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_program_part.

    DATA: ls_e071    TYPE e071,
          lt_objects TYPE STANDARD TABLE OF vrso.

    r_s_part-objtype = 'REPS'.
    r_s_part-objname = i_program.

    "Includes of function modules and methods are versioned as part of these objects
    ls_e071-pgmid    = 'LIMU'.
    ls_e071-object   = 'REPS'.
    ls_e071-obj_name = i_program.

    CALL FUNCTION 'SVRS_RESOLVE_E071_OBJ'
      EXPORTING
        e071_obj        = ls_e071
      TABLES
        obj_tab         = lt_objects
      EXCEPTIONS
        not_versionable = 1
        OTHERS          = 2.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DELETE lt_objects WHERE objtype = 'REPT' OR objtype = 'DOCU'.

    IF lines( lt_objects ) = 1.
      r_s_part-objtype = lt_objects[ 1 ]-objtype.
      r_s_part-objname = lt_objects[ 1 ]-objname.
    ENDIF.

  ENDMETHOD.

  METHOD _get_class_parts.

    DATA: ls_e071    TYPE e071,
          lt_objects TYPE STANDARD TABLE OF vrso,
          ls_part    TYPE ty_part_s.

    CLEAR r_t_parts.

    IF strlen( i_class_name ) > 30.
      RETURN.
    ENDIF.

    ls_e071-pgmid    = 'R3TR'.
    ls_e071-object   = mc_class.
    ls_e071-obj_name = i_class_name.

    SELECT SINGLE @abap_true
      FROM seoclass
      WHERE clsname = @i_class_name
        AND clstype = '0'
      INTO @DATA(l_exists).

    IF l_exists = abap_true.

      CALL FUNCTION 'SVRS_RESOLVE_E071_OBJ'
        EXPORTING
          e071_obj        = ls_e071
        TABLES
          obj_tab         = lt_objects
        EXCEPTIONS
          not_versionable = 1
          OTHERS          = 2.

      IF sy-subrc <> 0.
        CLEAR lt_objects.
      ENDIF.

    ENDIF.

    LOOP AT lt_objects ASSIGNING FIELD-SYMBOL(<ls_object>).

      CLEAR ls_part.

      ls_part-objtype = <ls_object>-objtype.
      ls_part-objname = <ls_object>-objname.
      ls_part-name = me->_get_class_part_name( i_objtype = ls_part-objtype i_objname = ls_part-objname ).

      IF ls_part-name IS NOT INITIAL AND NOT line_exists( r_t_parts[ name = ls_part-name ] ).
        APPEND ls_part TO r_t_parts.
      ENDIF.

    ENDLOOP.

    "Versions of deleted parts are still available in the version database
    DATA(l_methods) = replace( val = |{ i_class_name WIDTH = 30 }%| sub = '_' with = '#_' occ = 0 ).
    DATA(l_includes) = replace( val = |{ i_class_name WIDTH = 30 PAD = '=' }%| sub = '_' with = '#_' occ = 0 ).

    SELECT DISTINCT objtype, objname
      FROM vrsd
      WHERE ( objtype IN ( 'CPUB', 'CPRO', 'CPRI' ) AND objname = @i_class_name )
         OR ( objtype = 'METH' AND objname LIKE @l_methods ESCAPE '#' )
         OR ( objtype = 'CINC' AND objname LIKE @l_includes ESCAPE '#' )
      ORDER BY objtype, objname
      INTO TABLE @DATA(lt_vrsd).

    LOOP AT lt_vrsd ASSIGNING FIELD-SYMBOL(<ls_vrsd>).

      CLEAR ls_part.

      ls_part-objtype = <ls_vrsd>-objtype.
      ls_part-objname = <ls_vrsd>-objname.
      ls_part-name = me->_get_class_part_name( i_objtype = ls_part-objtype i_objname = ls_part-objname ).
      ls_part-deleted = abap_true.

      IF ls_part-name IS NOT INITIAL AND NOT line_exists( r_t_parts[ name = ls_part-name ] ).
        APPEND ls_part TO r_t_parts.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_class_part_name.

    CLEAR r_name.

    CASE i_objtype.

        "CLSD is only the generated frame of the class pool. The CLASS statement belongs to the public section
      WHEN 'CPUB'.

        r_name = 'PUBLIC' ##NO_TEXT.

      WHEN 'CPRO'.

        r_name = 'PROTECTED' ##NO_TEXT.

      WHEN 'CPRI'.

        r_name = 'PRIVATE' ##NO_TEXT.

      WHEN 'CINC' OR 'REPS'.

        "Same names as in the class tools
        r_name = SWITCH #( i_objname+30(5)
                           WHEN 'CCDEF' THEN `DEFINITIONS`
                           WHEN 'CCIMP' THEN `IMPLEMENTATIONS`
                           WHEN 'CCMAC' THEN `MACROS`
                           WHEN 'CCAU'  THEN `TESTCLASSES`
                           ELSE i_objname+30 ).

      WHEN 'METH'.

        r_name = i_objname+30.

        "Methods with the name of another part
        CASE r_name.
          WHEN 'PUBLIC' OR 'PROTECTED' OR 'PRIVATE' OR
               'DEFINITIONS' OR 'IMPLEMENTATIONS' OR 'MACROS' OR 'TESTCLASSES'.
            r_name = |METHOD:{ r_name }|.
        ENDCASE.

    ENDCASE.

  ENDMETHOD.

  METHOD _list_class_parts.

    DATA l_objname TYPE vrsd-objname.

    DATA(lt_parts) = me->_get_class_parts( i_class_name ).

    IF lt_parts IS INITIAL.
      r_response = |Class { i_class_name } not found.|.
      RETURN.
    ENDIF.

    l_objname = i_class_name.

    IF me->_is_authorized( i_objtype = CONV #( mc_class ) i_objname = l_objname ) = abap_false.
      r_response = |No authorization to read { mc_class } { i_class_name }.|.
      RETURN.
    ENDIF.

    SELECT objtype, objname, versno, datum, zeit
      FROM vrsd
      FOR ALL ENTRIES IN @lt_parts
      WHERE objtype = @lt_parts-objtype
        AND objname = @lt_parts-objname
      INTO TABLE @DATA(lt_vrsd).

    SORT lt_vrsd BY objtype objname datum DESCENDING zeit DESCENDING.

    r_response = |Object: { mc_class } { i_class_name }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The parts of a class have separate versions. Specify one of these parts to list its versions.|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.

    LOOP AT lt_parts ASSIGNING FIELD-SYMBOL(<ls_part>).

      DATA(l_count) = 0.

      LOOP AT lt_vrsd TRANSPORTING NO FIELDS
        WHERE objtype = <ls_part>-objtype
          AND objname = <ls_part>-objname.
        l_count = l_count + 1.
      ENDLOOP.

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Part: { <ls_part>-name }, Stored versions: { l_count }|.

      READ TABLE lt_vrsd ASSIGNING FIELD-SYMBOL(<ls_vrsd>)
        WITH KEY objtype = <ls_part>-objtype
                 objname = <ls_part>-objname.

      IF sy-subrc = 0 AND <ls_vrsd>-datum IS NOT INITIAL.
        r_response = |{ r_response }, Latest: { <ls_vrsd>-datum DATE = ISO }|.
      ENDIF.

      IF <ls_part>-deleted = abap_true.
        r_response = |{ r_response } (no longer exists)|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_versions.

    DATA: lt_versno   TYPE STANDARD TABLE OF vrsn,
          lt_versions TYPE STANDARD TABLE OF vrsd.

    CLEAR r_t_versions.

    CALL FUNCTION 'SVRS_GET_VERSION_DIRECTORY_46'
      EXPORTING
        objname                = i_s_part-objname
        objtype                = i_s_part-objtype
      TABLES
        lversno_list           = lt_versno
        version_list           = lt_versions
      EXCEPTIONS
        no_entry               = 1
        communication_failure_ = 2
        system_failure         = 3
        OTHERS                 = 4.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    LOOP AT lt_versions ASSIGNING FIELD-SYMBOL(<ls_version>).

      "Both tables have the same order. Only this one identifies the active and the inactive version
      READ TABLE lt_versno ASSIGNING FIELD-SYMBOL(<ls_versno>) INDEX sy-tabix.

      "Very old versions of programs are stored with another object type
      IF sy-subrc <> 0 OR <ls_version>-objtype <> i_s_part-objtype.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( versno  = <ls_versno>-versno
                      author  = <ls_version>-author
                      datum   = <ls_version>-datum
                      zeit    = <ls_version>-zeit
                      korrnum = <ls_version>-korrnum ) TO r_t_versions.

    ENDLOOP.

    IF r_t_versions IS INITIAL.
      RETURN.
    ENDIF.

    SELECT trkorr, langu, as4text
      FROM e07t
      FOR ALL ENTRIES IN @r_t_versions
      WHERE trkorr = @r_t_versions-korrnum
      INTO TABLE @DATA(lt_texts).

    LOOP AT r_t_versions ASSIGNING FIELD-SYMBOL(<ls_result>) WHERE korrnum IS NOT INITIAL.

      <ls_result>-text = VALUE #( lt_texts[ trkorr = <ls_result>-korrnum langu = sy-langu ]-as4text
                                  DEFAULT VALUE #( lt_texts[ trkorr = <ls_result>-korrnum ]-as4text OPTIONAL ) ).

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_version_label.

    r_label = SWITCH #( i_versno
                        WHEN mc_versno_active   THEN `active`
                        WHEN mc_versno_inactive THEN `inactive`
                        ELSE |{ i_versno ALPHA = OUT }| ).

    r_label = condense( r_label ).

  ENDMETHOD.

  METHOD _get_source.

    DATA lt_trdir TYPE STANDARD TABLE OF trdir.

    CLEAR: e_error, e_t_source.

    IF i_s_part-objtype = mc_function_module.

      me->_get_function_source(
        EXPORTING
          i_s_part   = i_s_part
          i_versno   = i_versno
        IMPORTING
          e_error    = e_error
          e_t_source = e_t_source
      ).

      RETURN.

    ENDIF.

    CALL FUNCTION 'SVRS_GET_REPS_FROM_OBJECT'
      EXPORTING
        object_name                  = i_s_part-objname
        object_type                  = i_s_part-objtype
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        repos_tab                    = e_t_source
        trdir_tab                    = lt_trdir
      EXCEPTIONS
        no_version                   = 1
        OTHERS                       = 2.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
    ENDIF.

  ENDMETHOD.

  METHOD _get_function_source.

    DATA: lt_source    TYPE ty_source_t,
          lt_interface TYPE ty_source_t,
          lt_fupar     TYPE STANDARD TABLE OF sfupararef,
          lt_enlfdir   TYPE STANDARD TABLE OF enlfdir,
          l_line       TYPE string.

    CLEAR: e_error, e_t_source.

    CALL FUNCTION 'SVRS_GET_VERSION_FUNC_40'
      EXPORTING
        object_name                  = i_s_part-objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        uincl_tab                    = lt_source
        enlfd_tab                    = lt_enlfdir
        fupar_tab                    = lt_fupar
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    "The parameters are not part of the source code. They are added in the format used by the function module tools
    SORT lt_fupar BY paramtype pposition.

    DATA(l_class_exceptions) = xsdbool( line_exists( lt_enlfdir[ exten3 = abap_true ] ) ).

    DO 5 TIMES.

      DATA(l_kind) = SWITCH sfupararef-paramtype( sy-index
                                                  WHEN 1 THEN 'I'
                                                  WHEN 2 THEN 'E'
                                                  WHEN 3 THEN 'C'
                                                  WHEN 4 THEN 'T'
                                                  WHEN 5 THEN 'X' ).

      DATA(l_first) = abap_true.

      LOOP AT lt_fupar ASSIGNING FIELD-SYMBOL(<ls_fupar>) WHERE paramtype = l_kind.

        IF l_first = abap_true.

          l_line = SWITCH #( l_kind
                             WHEN 'I' THEN `  IMPORTING`
                             WHEN 'E' THEN `  EXPORTING`
                             WHEN 'C' THEN `  CHANGING`
                             WHEN 'T' THEN `  TABLES`
                             WHEN 'X' THEN COND #( WHEN l_class_exceptions = abap_true THEN `  RAISING` ELSE `  EXCEPTIONS` ) ).

          APPEND VALUE #( line = l_line ) TO lt_interface.

          l_first = abap_false.

        ENDIF.

        IF l_kind = 'X'.
          APPEND VALUE #( line = |    { <ls_fupar>-parameter }| ) TO lt_interface.
          CONTINUE.
        ENDIF.

        IF l_kind = 'T' OR <ls_fupar>-reference = abap_true.
          l_line = |    { <ls_fupar>-parameter }|.
        ELSE.
          l_line = |    VALUE({ <ls_fupar>-parameter })|.
        ENDIF.

        IF <ls_fupar>-structure IS NOT INITIAL.

          l_line = |{ l_line } { COND string( WHEN <ls_fupar>-type = abap_true OR
                                                   <ls_fupar>-class = abap_true OR
                                                   <ls_fupar>-ref_class = abap_true
                                              THEN `TYPE`
                                              ELSE `LIKE` ) }|.

          IF <ls_fupar>-class = abap_true OR <ls_fupar>-ref_class = abap_true.
            l_line = |{ l_line } REF TO|.
          ELSEIF <ls_fupar>-line_of = abap_true.
            l_line = |{ l_line } LINE OF|.
          ELSEIF <ls_fupar>-table_of = abap_true.
            l_line = |{ l_line } TABLE OF|.
          ENDIF.

          l_line = |{ l_line } { <ls_fupar>-structure }|.

        ENDIF.

        IF <ls_fupar>-defaultval IS NOT INITIAL.
          l_line = |{ l_line } DEFAULT { <ls_fupar>-defaultval }|.
        ELSEIF <ls_fupar>-optional = abap_true.
          l_line = |{ l_line } OPTIONAL|.
        ENDIF.

        APPEND VALUE #( line = l_line ) TO lt_interface.

      ENDLOOP.

    ENDDO.

    DATA(l_function_found) = abap_false.
    DATA(l_in_comment) = abap_false.

    LOOP AT lt_source ASSIGNING FIELD-SYMBOL(<ls_source>).

      IF l_function_found = abap_false AND
         matches( val = condense( to_upper( <ls_source>-line ) ) regex = 'FUNCTION [^ ]+ ?\.' ).

        l_function_found = abap_true.
        l_in_comment = abap_true.

        IF lt_interface IS INITIAL.
          APPEND <ls_source> TO e_t_source.
          CONTINUE.
        ENDIF.

        APPEND VALUE #( line = condense( substring_before( val = |{ <ls_source>-line }| sub = '.' ) ) ) TO e_t_source.

        lt_interface[ lines( lt_interface ) ]-line = |{ lt_interface[ lines( lt_interface ) ]-line }.|.

        APPEND LINES OF lt_interface TO e_t_source.

        CONTINUE.

      ENDIF.

      "Generated comment block with the parameters
      IF l_in_comment = abap_true.

        IF strlen( <ls_source>-line ) >= 2 AND <ls_source>-line(2) = '*"'.
          CONTINUE.
        ENDIF.

        l_in_comment = abap_false.

      ENDIF.

      APPEND <ls_source> TO e_t_source.

    ENDLOOP.

    IF l_function_found = abap_false.
      INSERT LINES OF lt_interface INTO e_t_source INDEX 1.
    ENDIF.

  ENDMETHOD.

  METHOD _is_dictionary_part.

    r_is_dictionary = xsdbool( i_objtype = 'TABD' OR i_objtype = 'TABT' OR i_objtype = 'DTED' OR
                               i_objtype = 'DOMD' OR i_objtype = 'TTYD' ).

  ENDMETHOD.

  METHOD _get_definition.

    CLEAR: e_error, e_t_lines.

    CASE i_s_part-objtype.

      WHEN 'TABD'.

        me->_get_table( EXPORTING i_objname = i_s_part-objname i_versno = i_versno
                 IMPORTING e_error = e_error e_t_lines = e_t_lines ).

      WHEN 'TABT'.

        me->_get_technical_settings( EXPORTING i_objname = i_s_part-objname i_versno = i_versno
                 IMPORTING e_error = e_error e_t_lines = e_t_lines ).

      WHEN 'DTED'.

        me->_get_data_element( EXPORTING i_objname = i_s_part-objname i_versno = i_versno
                 IMPORTING e_error = e_error e_t_lines = e_t_lines ).

      WHEN 'DOMD'.

        me->_get_domain( EXPORTING i_objname = i_s_part-objname i_versno = i_versno
                 IMPORTING e_error = e_error e_t_lines = e_t_lines ).

      WHEN 'TTYD'.

        me->_get_table_type( EXPORTING i_objname = i_s_part-objname i_versno = i_versno
                 IMPORTING e_error = e_error e_t_lines = e_t_lines ).

    ENDCASE.

  ENDMETHOD.

  METHOD _get_table.

    DATA: lt_dd02v TYPE STANDARD TABLE OF dd02v,
          lt_dd03v TYPE STANDARD TABLE OF dd03v,
          lt_dd05v TYPE STANDARD TABLE OF dd05v,
          lt_dd08v TYPE STANDARD TABLE OF dd08v,
          lt_dd35v TYPE STANDARD TABLE OF dd35v,
          l_line   TYPE string.

    CLEAR: e_error, e_t_lines.

    CALL FUNCTION 'SVRS_GET_VERSION_TABD_40'
      EXPORTING
        object_name                  = i_objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        dd02v_tab                    = lt_dd02v
        dd03v_tab                    = lt_dd03v
        dd05v_tab                    = lt_dd05v
        dd08v_tab                    = lt_dd08v
        dd35v_tab                    = lt_dd35v
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    READ TABLE lt_dd02v ASSIGNING FIELD-SYMBOL(<ls_header>) INDEX 1.

    IF sy-subrc <> 0.
      e_error = |The version contains no definition.|.
      RETURN.
    ENDIF.

    me->_add_property( EXPORTING i_label = `Description` i_value = <ls_header>-ddtext CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Category` i_value = <ls_header>-tabclass CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Delivery Class` i_value = <ls_header>-contflag CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Data Maintenance` i_value = <ls_header>-mainflag CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Enhancement Category` i_value = <ls_header>-exclass CHANGING c_t_lines = e_t_lines ).

    APPEND `Fields:` TO e_t_lines.

    SORT lt_dd03v BY position.

    "Fields of includes belong to the version of the included structure
    LOOP AT lt_dd03v ASSIGNING FIELD-SYMBOL(<ls_field>) WHERE adminfield = '0' OR adminfield IS INITIAL.

      l_line = |  { <ls_field>-fieldname }|.

      IF <ls_field>-fieldname(1) = '.'.

        l_line = |{ l_line } { <ls_field>-precfield }|.

        IF <ls_field>-groupname IS NOT INITIAL.
          l_line = |{ l_line }, group { <ls_field>-groupname }|.
        ENDIF.

        IF <ls_field>-keyflag = abap_true.
          l_line = |{ l_line }, key|.
        ENDIF.

        APPEND l_line TO e_t_lines.
        CONTINUE.

      ENDIF.

      IF <ls_field>-rollname IS NOT INITIAL.
        l_line = |{ l_line } TYPE { COND string( WHEN <ls_field>-datatype = 'REF' THEN `REF TO ` ) }{ <ls_field>-rollname }|.
      ENDIF.

      DATA(l_type) = me->_get_type_text( i_datatype = <ls_field>-datatype
                                         i_length   = <ls_field>-leng
                                         i_decimals = <ls_field>-decimals ).

      IF l_type IS NOT INITIAL.
        l_line = COND #( WHEN <ls_field>-rollname IS INITIAL
                         THEN |{ l_line } TYPE { l_type }|
                         ELSE |{ l_line } ({ l_type })| ).
      ENDIF.

      IF <ls_field>-keyflag = abap_true.
        l_line = |{ l_line }, key|.
      ENDIF.

      IF <ls_field>-notnull = abap_true.
        l_line = |{ l_line }, not null|.
      ENDIF.

      IF <ls_field>-reffield IS NOT INITIAL.
        l_line = |{ l_line }, reference { <ls_field>-reftable }-{ <ls_field>-reffield }|.
      ENDIF.

      IF <ls_field>-ddtext IS NOT INITIAL.
        l_line = |{ l_line }, "{ <ls_field>-ddtext }"|.
      ENDIF.

      APPEND l_line TO e_t_lines.

    ENDLOOP.

    IF lt_dd08v IS NOT INITIAL.

      APPEND `Foreign Keys:` TO e_t_lines.

      SORT lt_dd08v BY fieldname.
      SORT lt_dd05v BY fieldname primpos.

      LOOP AT lt_dd08v ASSIGNING FIELD-SYMBOL(<ls_foreign_key>).

        l_line = |  { <ls_foreign_key>-fieldname }: check table { <ls_foreign_key>-checktable }|.

        IF <ls_foreign_key>-frkart IS NOT INITIAL.
          l_line = |{ l_line }, type { <ls_foreign_key>-frkart }|.
        ENDIF.

        IF <ls_foreign_key>-cardleft IS NOT INITIAL OR <ls_foreign_key>-card IS NOT INITIAL.
          l_line = |{ l_line }, cardinality { <ls_foreign_key>-cardleft }:{ <ls_foreign_key>-card }|.
        ENDIF.

        DATA(l_separator) = `, fields `.

        LOOP AT lt_dd05v ASSIGNING FIELD-SYMBOL(<ls_key_field>) WHERE fieldname = <ls_foreign_key>-fieldname.
          l_line = |{ l_line }{ l_separator }{ <ls_key_field>-fortable }-{ <ls_key_field>-forkey }|.
          l_separator = ` `.
        ENDLOOP.

        APPEND l_line TO e_t_lines.

      ENDLOOP.

    ENDIF.

    IF lt_dd35v IS NOT INITIAL.

      APPEND `Search Helps:` TO e_t_lines.

      SORT lt_dd35v BY fieldname.

      LOOP AT lt_dd35v ASSIGNING FIELD-SYMBOL(<ls_search_help>).
        "Search helps of the table itself have no field name
        APPEND |  { COND string( WHEN <ls_search_help>-fieldname IS INITIAL
                                 THEN `(table)`
                                 ELSE <ls_search_help>-fieldname ) }: { <ls_search_help>-shlpname }| TO e_t_lines.
      ENDLOOP.

    ENDIF.

  ENDMETHOD.

  METHOD _get_technical_settings.

    DATA lt_dd09v TYPE STANDARD TABLE OF dd09v.

    CLEAR: e_error, e_t_lines.

    CALL FUNCTION 'SVRS_GET_VERSION_TABT_40'
      EXPORTING
        object_name                  = i_objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        dd09v_tab                    = lt_dd09v
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    READ TABLE lt_dd09v ASSIGNING FIELD-SYMBOL(<ls_header>) INDEX 1.

    IF sy-subrc <> 0.
      e_error = |The version contains no definition.|.
      RETURN.
    ENDIF.

    me->_add_property( EXPORTING i_label = `Data Class` i_value = <ls_header>-tabart CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Size Category` i_value = <ls_header>-tabkat CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Buffering Allowed` i_value = <ls_header>-bufallow CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Buffering Type` i_value = <ls_header>-pufferung CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Buffering Key Fields` i_value = <ls_header>-schfeldanz CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Log Changes` i_value = <ls_header>-protokoll CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Storage Type` i_value = <ls_header>-roworcolst CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Sharing Type` i_value = <ls_header>-sharingtype CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Write Access Only With Java` i_value = <ls_header>-javaonly CHANGING c_t_lines = e_t_lines ).

  ENDMETHOD.

  METHOD _get_data_element.

    DATA lt_dd04v TYPE STANDARD TABLE OF dd04v.

    CLEAR: e_error, e_t_lines.

    CALL FUNCTION 'SVRS_GET_VERSION_DTED_40'
      EXPORTING
        object_name                  = i_objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        dd04v_tab                    = lt_dd04v
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    READ TABLE lt_dd04v ASSIGNING FIELD-SYMBOL(<ls_header>) INDEX 1.

    IF sy-subrc <> 0.
      e_error = |The version contains no definition.|.
      RETURN.
    ENDIF.

    me->_add_property( EXPORTING i_label = `Description` i_value = <ls_header>-ddtext CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Label Short` i_value = <ls_header>-scrtext_s CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Label Medium` i_value = <ls_header>-scrtext_m CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Label Long` i_value = <ls_header>-scrtext_l CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Label Heading` i_value = <ls_header>-reptext CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Length Short` i_value = <ls_header>-scrlen1 CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Length Medium` i_value = <ls_header>-scrlen2 CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Length Long` i_value = <ls_header>-scrlen3 CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Length Heading` i_value = <ls_header>-headlen CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Domain Name` i_value = <ls_header>-domname CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Type`
                                 i_value = me->_get_type_text( i_datatype = <ls_header>-datatype
                                                               i_length   = <ls_header>-leng
                                                               i_decimals = <ls_header>-decimals )
                       CHANGING  c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Reference Kind` i_value = <ls_header>-refkind CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Reference Type` i_value = <ls_header>-reftype CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Search Help` i_value = <ls_header>-shlpname CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Search Help Parameter` i_value = <ls_header>-shlpfield CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Parameter ID` i_value = <ls_header>-memoryid CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Change Document` i_value = <ls_header>-logflag CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Default Component Name` i_value = <ls_header>-deffdname CHANGING c_t_lines = e_t_lines ).

  ENDMETHOD.

  METHOD _get_domain.

    DATA: lt_dd01v TYPE STANDARD TABLE OF dd01v,
          lt_dd07v TYPE STANDARD TABLE OF dd07v,
          l_line   TYPE string.

    CLEAR: e_error, e_t_lines.

    CALL FUNCTION 'SVRS_GET_VERSION_DOMD_40'
      EXPORTING
        object_name                  = i_objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        dd01v_tab                    = lt_dd01v
        dd07v_tab                    = lt_dd07v
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    READ TABLE lt_dd01v ASSIGNING FIELD-SYMBOL(<ls_header>) INDEX 1.

    IF sy-subrc <> 0.
      e_error = |The version contains no definition.|.
      RETURN.
    ENDIF.

    me->_add_property( EXPORTING i_label = `Description` i_value = <ls_header>-ddtext CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Type`
                                 i_value = me->_get_type_text( i_datatype = <ls_header>-datatype
                                                               i_length   = <ls_header>-leng
                                                               i_decimals = <ls_header>-decimals )
                       CHANGING  c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Output Length` i_value = <ls_header>-outputlen CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Conversion Routine` i_value = <ls_header>-convexit CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Case Sensitive` i_value = <ls_header>-lowercase CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Sign` i_value = <ls_header>-signflag CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Value Table` i_value = <ls_header>-entitytab CHANGING c_t_lines = e_t_lines ).

    IF lt_dd07v IS INITIAL.
      RETURN.
    ENDIF.

    APPEND `Fixed Values:` TO e_t_lines.

    SORT lt_dd07v BY valpos.

    LOOP AT lt_dd07v ASSIGNING FIELD-SYMBOL(<ls_value>).

      l_line = |  '{ <ls_value>-domvalue_l }'|.

      IF <ls_value>-domvalue_h IS NOT INITIAL.
        l_line = |{ l_line } - '{ <ls_value>-domvalue_h }'|.
      ENDIF.

      APPEND |{ l_line }: { <ls_value>-ddtext }| TO e_t_lines.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_table_type.

    DATA: lt_dd40v TYPE STANDARD TABLE OF dd40v,
          lt_dd42v TYPE STANDARD TABLE OF dd42v,
          lt_dd43v TYPE STANDARD TABLE OF dd43v.

    CLEAR: e_error, e_t_lines.

    CALL FUNCTION 'SVRS_GET_VERSION_TTYD_40'
      EXPORTING
        object_name                  = i_objname
        versno                       = i_versno
        iv_no_release_transformation = abap_true
      TABLES
        dd40v_tab                    = lt_dd40v
        dd42v_tab                    = lt_dd42v
        dd43v_tab                    = lt_dd43v
      EXCEPTIONS
        no_version                   = 1
        system_failure               = 2
        communication_failure        = 3
        OTHERS                       = 4.

    IF sy-subrc <> 0.
      e_error = me->_get_message( ).
      RETURN.
    ENDIF.

    READ TABLE lt_dd40v ASSIGNING FIELD-SYMBOL(<ls_header>) INDEX 1.

    IF sy-subrc <> 0.
      e_error = |The version contains no definition.|.
      RETURN.
    ENDIF.

    me->_add_property( EXPORTING i_label = `Description` i_value = <ls_header>-ddtext CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Line Type` i_value = <ls_header>-rowtype CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Row Kind` i_value = <ls_header>-rowkind CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Reference Type` i_value = <ls_header>-reftype CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Type`
                                 i_value = me->_get_type_text( i_datatype = <ls_header>-datatype
                                                               i_length   = <ls_header>-leng
                                                               i_decimals = <ls_header>-decimals )
                       CHANGING  c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Table Type Kind` i_value = <ls_header>-ttypkind CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Range Component Type` i_value = <ls_header>-range_ctyp CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Initial Number of Rows` i_value = <ls_header>-occurs CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Access Mode` i_value = <ls_header>-accessmode CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Key Def.` i_value = <ls_header>-keydef CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Key Kind` i_value = <ls_header>-keykind CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Key Alias` i_value = <ls_header>-alias CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Generic` i_value = <ls_header>-generic CHANGING c_t_lines = e_t_lines ).
    me->_add_property( EXPORTING i_label = `Further Secondary Keys` i_value = <ls_header>-furtherseckey CHANGING c_t_lines = e_t_lines ).

    SORT lt_dd42v BY seckeyname keyfdpos.
    SORT lt_dd43v BY seckeyname.

    "The components of the primary key have no key name
    LOOP AT lt_dd42v ASSIGNING FIELD-SYMBOL(<ls_component>) WHERE seckeyname IS INITIAL.

      IF sy-tabix = 1.
        APPEND `Key Components:` TO e_t_lines.
      ENDIF.

      APPEND |  { <ls_component>-keyfield }| TO e_t_lines.

    ENDLOOP.

    LOOP AT lt_dd43v ASSIGNING FIELD-SYMBOL(<ls_key>).

      APPEND |Secondary Key: { <ls_key>-seckeyname }| TO e_t_lines.

      me->_add_property( EXPORTING i_label = `  Description` i_value = <ls_key>-keydescription CHANGING c_t_lines = e_t_lines ).
      me->_add_property( EXPORTING i_label = `  Unique` i_value = <ls_key>-seckeyunique CHANGING c_t_lines = e_t_lines ).
      me->_add_property( EXPORTING i_label = `  Access Mode` i_value = <ls_key>-accessmode CHANGING c_t_lines = e_t_lines ).
      me->_add_property( EXPORTING i_label = `  Key Def.` i_value = <ls_key>-kind CHANGING c_t_lines = e_t_lines ).

      LOOP AT lt_dd42v ASSIGNING <ls_component> WHERE seckeyname = <ls_key>-seckeyname.
        APPEND |  Component: { <ls_component>-keyfield }| TO e_t_lines.
      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.

  METHOD _add_property.

    IF i_value IS INITIAL.
      RETURN.
    ENDIF.

    DATA(l_value) = condense( |{ i_value }| ).

    "Numbers are stored with leading zeros
    IF l_value CO '0123456789'.
      l_value = condense( |{ l_value ALPHA = OUT }| ).
    ENDIF.

    APPEND |{ i_label }: { l_value }| TO c_t_lines.

  ENDMETHOD.

  METHOD _get_type_text.

    DATA: l_length   TYPE i,
          l_decimals TYPE i.

    r_text = i_datatype.

    IF r_text IS INITIAL.
      RETURN.
    ENDIF.

    l_length = i_length.
    l_decimals = i_decimals.

    IF l_decimals > 0.
      r_text = |{ r_text }({ l_length },{ l_decimals })|.
    ELSEIF l_length > 0.
      r_text = |{ r_text }({ l_length })|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_message.

    IF sy-msgid IS INITIAL.
      r_message = |SAP returned no reason.|.
      RETURN.
    ENDIF.

    MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
      WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4
      INTO r_message.

  ENDMETHOD.

ENDCLASS.

