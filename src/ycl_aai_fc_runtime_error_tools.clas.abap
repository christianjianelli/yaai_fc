CLASS ycl_aai_fc_runtime_error_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_dumpinfo_s,
             sydate       TYPE sydatum,
             sytime       TYPE syuzeit,
             syhost       TYPE syhost,
             syuser       TYPE syuname,
             mandt        TYPE mandt,
             modno        TYPE sywpid,
             program_name TYPE progname,
             subc         TYPE subc,
             include_name TYPE progname,
             line_number  TYPE abp_sline,
             shorttext    TYPE string,
             explanation  TYPE string,
             description  TYPE string,
             source_code  TYPE string,
           END OF ty_dumpinfo_s,

           ty_dumpinfo_t TYPE STANDARD TABLE OF ty_dumpinfo_s.

    CONSTANTS: mc_default_max_rows TYPE i VALUE 50,
               mc_max_rows         TYPE i VALUE 200.

    METHODS get_runtime_errors
      IMPORTING
                i_date            TYPE yde_aai_fc_date
                i_time_from       TYPE yde_aai_fc_time OPTIONAL
                i_time_to         TYPE yde_aai_fc_time OPTIONAL
      RETURNING VALUE(r_response) TYPE string.

    "Lists the runtime errors of the current client, newest first, one line for each error
    METHODS search
      IMPORTING
                i_date_from       TYPE yde_aai_fc_date OPTIONAL
                i_time_from       TYPE yde_aai_fc_time OPTIONAL
                i_date_to         TYPE yde_aai_fc_date OPTIONAL
                i_time_to         TYPE yde_aai_fc_time OPTIONAL
                i_user            TYPE yde_aai_fc_dump_user OPTIONAL
                i_program         TYPE yde_aai_fc_dump_program OPTIONAL
                i_error_id        TYPE yde_aai_fc_dump_error OPTIONAL
                i_max_rows        TYPE yde_aai_fc_max_rows DEFAULT mc_default_max_rows
      RETURNING VALUE(r_response) TYPE string.

    "Returns the details of one runtime error. The ID comes from the method search
    METHODS read
      IMPORTING
                i_id              TYPE yde_aai_fc_dump_id
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES: BEGIN OF ty_runtime_error_s,
             datum     TYPE snap-datum,
             uzeit     TYPE snap-uzeit,
             ahost     TYPE snap-ahost,
             uname     TYPE snap-uname,
             modno     TYPE snap-modno,
             error_id  TYPE string,
             exception TYPE string,
             program   TYPE progname,
             include   TYPE progname,
             line      TYPE i,
           END OF ty_runtime_error_s,

           ty_runtime_error_t TYPE STANDARD TABLE OF ty_runtime_error_s WITH EMPTY KEY.

    CONSTANTS mc_max_stack_entries TYPE i VALUE 50.

    DATA _max_lines TYPE i VALUE 30.

    METHODS _get_runtime_errors
      IMPORTING
        i_date             TYPE yde_aai_fc_date
        i_time_from        TYPE yde_aai_fc_time OPTIONAL
        i_time_to          TYPE yde_aai_fc_time OPTIONAL
      EXPORTING
        e_t_runtime_errors TYPE ty_dumpinfo_t.

    METHODS _get_method_name_from_include
      IMPORTING
        i_include     TYPE clike
      EXPORTING
        e_method_name TYPE clike.

    METHODS _get_abap_program_type
      IMPORTING
                i_prog_name   TYPE clike
      RETURNING VALUE(r_subc) TYPE subc.

    METHODS _get_source_code_extract
      IMPORTING
                i_prog_name                  TYPE clike
                i_line_number                TYPE i
      RETURNING VALUE(r_source_code_extract) TYPE string.

    METHODS _calculate_start_end
      IMPORTING
        i_cursor_line TYPE i
        i_lines       TYPE i
      EXPORTING
        e_start_line  TYPE i
        e_end_line    TYPE i.

    METHODS _parse_field_list
      IMPORTING
        i_field_list       TYPE string
      CHANGING
        ch_s_runtime_error TYPE ty_runtime_error_s.

    METHODS _get_id
      IMPORTING
                i_s_runtime_error TYPE ty_runtime_error_s
      RETURNING VALUE(r_id)       TYPE string.

    METHODS _get_object_name
      IMPORTING
                i_program            TYPE progname
      RETURNING VALUE(r_object_name) TYPE string.

    METHODS _matches_program
      IMPORTING
                i_program        TYPE progname
                i_pattern        TYPE string
      RETURNING VALUE(r_matches) TYPE abap_bool.

    METHODS _is_customer_program
      IMPORTING
                i_program            TYPE progname
      RETURNING VALUE(r_is_customer) TYPE abap_bool.

    METHODS _get_position_text
      IMPORTING
                i_program              TYPE progname
                i_include              TYPE progname
                i_line                 TYPE i
      RETURNING VALUE(r_position_text) TYPE string.

    METHODS _get_source_section
      IMPORTING
                i_title                 TYPE string
                i_include               TYPE progname
                i_line                  TYPE i
                i_date                  TYPE d
                i_time                  TYPE t
      RETURNING VALUE(r_source_section) TYPE string.

ENDCLASS.



CLASS ycl_aai_fc_runtime_error_tools IMPLEMENTATION.

  METHOD get_runtime_errors.

    me->_get_runtime_errors(
      EXPORTING
        i_date             = i_date
        i_time_from        = i_time_from
        i_time_to          = i_time_to
      IMPORTING
        e_t_runtime_errors = DATA(lt_runtime_errors)
    ).

    IF lt_runtime_errors IS INITIAL.

      r_response = 'No runtime errors found.'.

      RETURN.

    ENDIF.

    LOOP AT lt_runtime_errors ASSIGNING FIELD-SYMBOL(<ls_runtime_errors>).

      IF r_response IS NOT INITIAL.
        r_response = r_response && cl_abap_char_utilities=>newline.
      ENDIF.

      <ls_runtime_errors>-subc = me->_get_abap_program_type( <ls_runtime_errors>-program_name ).

      IF <ls_runtime_errors>-subc = 'K'.

        DATA(l_class_name) = cl_oo_classname_service=>get_clsname_by_include( incname = <ls_runtime_errors>-program_name ).

        <ls_runtime_errors>-program_name = l_class_name.

        me->_get_method_name_from_include(
          EXPORTING
            i_include     = <ls_runtime_errors>-include_name
          IMPORTING
            e_method_name = <ls_runtime_errors>-include_name ).

        r_response = |{ r_response }Class: { <ls_runtime_errors>-program_name }{ cl_abap_char_utilities=>newline }|.
        r_response = |{ r_response }Method: { <ls_runtime_errors>-include_name }{ cl_abap_char_utilities=>newline }|.

      ELSE.

        r_response = |{ r_response }Program: { <ls_runtime_errors>-program_name }{ cl_abap_char_utilities=>newline }|.
        r_response = |{ r_response }Include: { <ls_runtime_errors>-include_name }{ cl_abap_char_utilities=>newline }|.

      ENDIF.

      r_response = |{ r_response }Line Number: { <ls_runtime_errors>-line_number }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Short Text: { <ls_runtime_errors>-shorttext }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Explanation: { <ls_runtime_errors>-explanation }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Description: { <ls_runtime_errors>-description }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Source code extract: { cl_abap_char_utilities=>newline }{ <ls_runtime_errors>-source_code }{ cl_abap_char_utilities=>newline }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD search.

    DATA: lt_runtime_errors TYPE ty_runtime_error_t,
          ls_runtime_error  TYPE ty_runtime_error_s,
          l_field_list      TYPE string,
          l_position_text   TYPE string,
          l_truncated       TYPE abap_bool.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    DATA(l_user) = to_upper( condense( i_user ) ).
    DATA(l_program) = to_upper( condense( i_program ) ).
    DATA(l_error_id) = to_upper( condense( i_error_id ) ).

    "Default: the runtime errors of today
    DATA(l_date_to) = COND d( WHEN i_date_to IS INITIAL THEN sy-datum ELSE i_date_to ).

    DATA(l_date_from) = COND d( WHEN i_date_from IS NOT INITIAL THEN i_date_from
                                ELSE l_date_to ).

    "In function calls of agents, omitted parameters are passed with initial values
    DATA(l_time_to) = COND t( WHEN i_time_to IS INITIAL THEN '235959' ELSE i_time_to ).

    DATA(l_from_text) = |{ l_date_from DATE = ISO } { i_time_from TIME = ISO }|.
    DATA(l_to_text) = |{ l_date_to DATE = ISO } { l_time_to TIME = ISO }|.

    IF l_date_from > l_date_to OR ( l_date_from = l_date_to AND i_time_from > l_time_to ).

      r_response = |The start of the period ({ l_from_text }) is after its end ({ l_to_text }).|.

      RETURN.

    ENDIF.

    DATA(l_max_rows) = COND i( WHEN i_max_rows < 1 THEN mc_default_max_rows
                               WHEN i_max_rows > mc_max_rows THEN mc_max_rows
                               ELSE i_max_rows ).

    "The error ID, the exception and the position are at the beginning of the field list
    SELECT datum, uzeit, ahost, uname, modno, flist, flist02
      FROM snap
      WHERE datum BETWEEN @l_date_from AND @l_date_to
        AND mandt = @sy-mandt
        AND seqno = '000'
      ORDER BY datum DESCENDING, uzeit DESCENDING
      INTO @DATA(ls_snap).

      IF ls_snap-datum = l_date_from AND ls_snap-uzeit < i_time_from.
        CONTINUE.
      ENDIF.

      IF ls_snap-datum = l_date_to AND ls_snap-uzeit > l_time_to.
        CONTINUE.
      ENDIF.

      IF l_user IS NOT INITIAL AND NOT |{ ls_snap-uname }| CP l_user.
        CONTINUE.
      ENDIF.

      CLEAR ls_runtime_error.

      ls_runtime_error = CORRESPONDING #( ls_snap ).

      CONCATENATE ls_snap-flist ls_snap-flist02 INTO l_field_list RESPECTING BLANKS.

      me->_parse_field_list(
        EXPORTING
          i_field_list       = l_field_list
        CHANGING
          ch_s_runtime_error = ls_runtime_error ).

      IF l_error_id IS NOT INITIAL AND NOT ls_runtime_error-error_id CP l_error_id.
        CONTINUE.
      ENDIF.

      IF l_program IS NOT INITIAL AND me->_matches_program( i_program = ls_runtime_error-program
                                                            i_pattern = l_program ) = abap_false.
        CONTINUE.
      ENDIF.

      IF lines( lt_runtime_errors ) >= l_max_rows.
        l_truncated = abap_true.
        EXIT.
      ENDIF.

      APPEND ls_runtime_error TO lt_runtime_errors.

    ENDSELECT.

    r_response = |Period: { l_from_text } to { l_to_text }{ l_newline }| &&
                 |Current system date and time: { sy-datum DATE = ISO } { sy-uzeit TIME = ISO }{ l_newline }{ l_newline }|.

    IF lt_runtime_errors IS INITIAL.

      r_response = |{ r_response }No runtime errors found.|.

      RETURN.

    ENDIF.

    IF l_truncated = abap_true.
      r_response = |{ r_response }The newest { l_max_rows } runtime errors are shown. There are more; restrict the search to see them.{ l_newline }|.
    ELSE.
      r_response = |{ r_response }Runtime errors found: { lines( lt_runtime_errors ) } (newest first){ l_newline }|.
    ENDIF.

    LOOP AT lt_runtime_errors ASSIGNING FIELD-SYMBOL(<ls_runtime_error>).

      r_response = |{ r_response } - ID: { me->_get_id( <ls_runtime_error> ) }, | &&
                   |{ <ls_runtime_error>-datum DATE = ISO } { <ls_runtime_error>-uzeit TIME = ISO }, | &&
                   |User: { <ls_runtime_error>-uname }, | &&
                   |Error: { <ls_runtime_error>-error_id }|.

      IF <ls_runtime_error>-exception IS NOT INITIAL.
        r_response = |{ r_response }, Exception: { <ls_runtime_error>-exception }|.
      ENDIF.

      IF <ls_runtime_error>-program IS NOT INITIAL.

        l_position_text = me->_get_position_text( i_program = <ls_runtime_error>-program
                                                  i_include = <ls_runtime_error>-include
                                                  i_line    = <ls_runtime_error>-line ).

        r_response = |{ r_response }, { l_position_text }|.

      ENDIF.

      r_response = |{ r_response }{ l_newline }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD read.

    DATA: lt_ft              TYPE rsdump_ft_it,
          l_date             TYPE snap-datum,
          l_time             TYPE snap-uzeit,
          l_modno            TYPE snap-modno,
          l_host             TYPE snap-ahost,
          l_date_text        TYPE string,
          l_time_text        TYPE string,
          l_modno_text       TYPE string,
          l_host_text        TYPE string,
          l_exception        TYPE string,
          l_position_text    TYPE string,
          l_short_text       TYPE string,
          l_explanation      TYPE string,
          l_description      TYPE string,
          l_correction_hints TYPE string,
          l_entries          TYPE i.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    DATA(l_id) = condense( i_id ).

    "Date, time, work process and application server, see method _get_id
    FIND REGEX '^(\d{8})-(\d{6})-(\d{1,5})-(\S{1,32})$' IN l_id
      SUBMATCHES l_date_text l_time_text l_modno_text l_host_text.

    IF sy-subrc <> 0.

      r_response = |The ID { i_id } is invalid. Search for the runtime errors to get their IDs.|.

      RETURN.

    ENDIF.

    l_date = l_date_text.
    l_time = l_time_text.
    l_modno = l_modno_text.
    l_host = l_host_text.

    SELECT datum, uzeit, ahost, uname, mandt, modno
      FROM snap
      WHERE datum = @l_date
        AND uzeit = @l_time
        AND ahost = @l_host
        AND mandt = @sy-mandt
        AND modno = @l_modno
        AND seqno = '000'
      ORDER BY uname
      INTO TABLE @DATA(lt_snap)
      UP TO 1 ROWS.

    IF lt_snap IS INITIAL.

      r_response = |The runtime error { i_id } was not found in client { sy-mandt }. Old runtime errors are deleted regularly.|.

      RETURN.

    ENDIF.

    DATA(ls_snap) = lt_snap[ 1 ].

    CALL FUNCTION 'RS_ST22_GET_FT'
      EXPORTING
        datum = ls_snap-datum
        uzeit = ls_snap-uzeit
        uname = ls_snap-uname
        ahost = ls_snap-ahost
        modno = ls_snap-modno
        mandt = ls_snap-mandt
      IMPORTING
        ft    = lt_ft.

    IF lt_ft IS INITIAL.

      r_response = |The content of the runtime error { i_id } could not be read.|.

      RETURN.

    ENDIF.

    "Uses the runtime error read by RS_ST22_GET_FT
    CALL FUNCTION 'RS_ST22_READ_SNAPT'
      IMPORTING
        shorttext       = l_short_text
        explanation     = l_explanation
        description     = l_description
        correctionhints = l_correction_hints.

    DATA(ls_position) = cl_st22_tools=>get_dumped_srcpos( lt_ft ).
    DATA(ls_cause) = cl_st22_tools=>get_faulty_srcpos( lt_ft ).
    DATA(lt_stack) = cl_st22_tools=>get_abap_callstack( lt_ft ).

    READ TABLE lt_ft ASSIGNING FIELD-SYMBOL(<ls_ft>) WITH KEY id = cl_st22_tools=>c_attr_errid.

    IF sy-subrc = 0.
      r_response = |Runtime error: { <ls_ft>-value }{ l_newline }|.
    ENDIF.

    READ TABLE lt_ft ASSIGNING <ls_ft> WITH KEY id = 'XC'.

    IF sy-subrc = 0.
      l_exception = condense( |{ <ls_ft>-value }| ).
    ENDIF.

    IF l_exception IS NOT INITIAL.
      r_response = |{ r_response }Exception: { l_exception }{ l_newline }|.
    ENDIF.

    l_position_text = me->_get_position_text( i_program = CONV #( ls_position-prog )
                                              i_include = CONV #( ls_position-include )
                                              i_line    = ls_position-line ).

    r_response = |{ r_response }Date and time: { ls_snap-datum DATE = ISO } { ls_snap-uzeit TIME = ISO }{ l_newline }| &&
                 |User: { ls_snap-uname }{ l_newline }| &&
                 |Application server: { ls_snap-ahost }{ l_newline }| &&
                 |Terminated at: { l_position_text }{ l_newline }|.

    "The program that caused the error is not always the terminated one
    IF ls_cause <> ls_position AND ls_cause-prog <> cl_st22_tools=>c_unknown_pgm.

      l_position_text = me->_get_position_text( i_program = CONV #( ls_cause-prog )
                                                i_include = CONV #( ls_cause-include )
                                                i_line    = ls_cause-line ).

      r_response = |{ r_response }Probable cause at: { l_position_text }{ l_newline }|.

    ENDIF.

    r_response = |{ r_response }{ l_newline }Short text:{ l_newline }{ l_short_text }{ l_newline }|.

    IF l_explanation IS NOT INITIAL.
      r_response = |{ r_response }{ l_newline }What happened:{ l_newline }{ l_explanation }{ l_newline }|.
    ENDIF.

    IF l_description IS NOT INITIAL.
      r_response = |{ r_response }{ l_newline }Error analysis:{ l_newline }{ l_description }{ l_newline }|.
    ENDIF.

    IF l_correction_hints IS NOT INITIAL.
      r_response = |{ r_response }{ l_newline }How to correct the error:{ l_newline }{ l_correction_hints }{ l_newline }|.
    ENDIF.

    r_response = r_response && me->_get_source_section( i_title   = `Source code at the termination:`
                                                        i_include = CONV #( ls_position-include )
                                                        i_line    = ls_position-line
                                                        i_date    = ls_snap-datum
                                                        i_time    = ls_snap-uzeit ).

    "If the error occurred in an SAP program, the last customer program in the call stack is usually the relevant one
    IF me->_is_customer_program( CONV #( ls_position-prog ) ) = abap_false.

      LOOP AT lt_stack ASSIGNING FIELD-SYMBOL(<ls_stack>).

        IF me->_is_customer_program( <ls_stack>-program ) = abap_false.
          CONTINUE.
        ENDIF.

        l_position_text = me->_get_position_text( i_program = <ls_stack>-program
                                                  i_include = <ls_stack>-include
                                                  i_line    = <ls_stack>-linenr ).

        r_response = |{ r_response }{ l_newline }Last customer program in the call stack: { l_position_text }{ l_newline }|.

        r_response = r_response && me->_get_source_section( i_title   = `Source code of the last customer program:`
                                                            i_include = <ls_stack>-include
                                                            i_line    = <ls_stack>-linenr
                                                            i_date    = ls_snap-datum
                                                            i_time    = ls_snap-uzeit ).

        EXIT.

      ENDLOOP.

    ENDIF.

    IF lt_stack IS INITIAL.
      RETURN.
    ENDIF.

    r_response = |{ r_response }{ l_newline }ABAP call stack (last call first):{ l_newline }|.

    LOOP AT lt_stack ASSIGNING <ls_stack>.

      l_entries = l_entries + 1.

      IF l_entries > mc_max_stack_entries.
        r_response = |{ r_response }({ lines( lt_stack ) - mc_max_stack_entries } more entries are not shown){ l_newline }|.
        EXIT.
      ENDIF.

      r_response = |{ r_response }{ <ls_stack>-index } { condense( |{ <ls_stack>-eventtype }| ) } { condense( |{ <ls_stack>-event }| ) }, | &&
                   |{ me->_get_object_name( <ls_stack>-program ) }, include { <ls_stack>-include }, line { <ls_stack>-linenr }{ l_newline }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_runtime_errors.

    DATA: lt_ft        TYPE rsdump_ft_it,
          lt_rng_uzeit TYPE RANGE OF tims.

    FREE e_t_runtime_errors.

    IF i_time_from IS NOT INITIAL AND i_time_to IS INITIAL.
      APPEND VALUE #( sign = 'I' option = 'GE' low = i_time_from ) TO lt_rng_uzeit.
    ENDIF.

    IF i_time_to IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'BT' low = i_time_from high = i_time_to ) TO lt_rng_uzeit.
    ENDIF.

    SELECT datum, uzeit, ahost, uname, mandt, modno, seqno
      FROM snap
      INTO TABLE @DATA(lt_snap)
      WHERE datum = @i_date
      AND uzeit IN @lt_rng_uzeit
      AND mandt = @sy-mandt
      AND seqno = '000'.

    LOOP AT lt_snap ASSIGNING FIELD-SYMBOL(<ls_snap>).

      APPEND INITIAL LINE TO e_t_runtime_errors ASSIGNING FIELD-SYMBOL(<ls_runtime_error>).

      <ls_runtime_error>-sydate = <ls_snap>-datum.
      <ls_runtime_error>-sytime = <ls_snap>-uzeit.
      <ls_runtime_error>-syhost = <ls_snap>-ahost.
      <ls_runtime_error>-syuser = <ls_snap>-uname.
      <ls_runtime_error>-mandt  = <ls_snap>-mandt.
      <ls_runtime_error>-modno  = <ls_snap>-modno.

      CALL FUNCTION 'RS_ST22_GET_FT'
        EXPORTING
          datum = <ls_snap>-datum
          uzeit = <ls_snap>-uzeit
          uname = <ls_snap>-uname
          ahost = <ls_snap>-ahost
          modno = <ls_snap>-modno
          mandt = <ls_snap>-mandt
        IMPORTING
          ft    = lt_ft.

      CALL FUNCTION 'RS_ST22_READ_SNAPT'
        IMPORTING
          shorttext   = <ls_runtime_error>-shorttext
          explanation = <ls_runtime_error>-explanation
          description = <ls_runtime_error>-description.

      READ TABLE lt_ft ASSIGNING FIELD-SYMBOL(<ls_ft>)
        WITH KEY id = 'AP'.

      IF sy-subrc = 0.
        <ls_runtime_error>-program_name = <ls_ft>-value.
      ENDIF.

      READ TABLE lt_ft ASSIGNING <ls_ft>
        WITH KEY id = 'AI'.

      IF sy-subrc = 0.
        <ls_runtime_error>-include_name = <ls_ft>-value.
      ENDIF.

      READ TABLE lt_ft ASSIGNING <ls_ft>
        WITH KEY id = 'AL'.

      IF sy-subrc = 0.
        <ls_runtime_error>-line_number = <ls_ft>-value.
      ENDIF.

    ENDLOOP.

    SORT e_t_runtime_errors BY program_name include_name line_number.

    DELETE ADJACENT DUPLICATES FROM e_t_runtime_errors COMPARING program_name include_name line_number.

    LOOP AT e_t_runtime_errors ASSIGNING <ls_runtime_error>.

      <ls_runtime_error>-source_code = me->_get_source_code_extract(
        EXPORTING
          i_prog_name = COND #( WHEN <ls_runtime_error>-include_name IS NOT INITIAL
                                          THEN <ls_runtime_error>-include_name
                                          ELSE <ls_runtime_error>-program_name )
          i_line_number = CONV #( <ls_runtime_error>-line_number )
      ).

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_method_name_from_include.

    DATA: lo_clif_incl_naming TYPE REF TO if_oo_clif_incl_naming,
          lo_include_naming   TYPE REF TO if_oo_class_incl_naming.

    DATA: l_progname    TYPE programm,
          l_method_name TYPE seocpdname.

    l_progname = i_include.

    cl_oo_include_naming=>get_instance_by_include(
        EXPORTING
          progname       =  l_progname               " Include Name
        RECEIVING
          cifref         =  lo_clif_incl_naming
        EXCEPTIONS
          no_objecttype  = 1
          internal_error = 2
          OTHERS         = 3 ).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    lo_include_naming ?= lo_clif_incl_naming.

    lo_include_naming->get_mtdname_by_include(
      EXPORTING
        progname                     =  l_progname                " Include Name
      RECEIVING
        mtdname                      =  l_method_name
      EXCEPTIONS
        wrong_class                  = 1
        internal_method_not_existing = 2
        OTHERS                       = 3
    ).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    e_method_name = l_method_name.

  ENDMETHOD.

  METHOD _get_abap_program_type.

    SELECT SINGLE subc
      FROM progdir
      INTO r_subc
      WHERE name = i_prog_name
        AND state = 'A'.

*    SUBC values meaning
*    1   Executable program
*    I   INCLUDE program
*    M   Module Pool
*    F   Function group
*    S   Subroutine Pool
*    J   Interface pool
*    K   Class pool
*    T   Type Pool
*    X   Transformation (XSLT or ST Program)
*    Q   Database Procedure Proxy

  ENDMETHOD.

  METHOD _get_source_code_extract.

    DATA lt_read_report_source TYPE TABLE OF string.

    DATA l_line TYPE string.

    FREE r_source_code_extract.

    READ REPORT i_prog_name INTO lt_read_report_source.

    IF lt_read_report_source IS INITIAL.
      RETURN.
    ENDIF.

    me->_calculate_start_end(
      EXPORTING
        i_cursor_line = i_line_number
        i_lines       = lines( lt_read_report_source )
      IMPORTING
        e_start_line  = DATA(l_start_line)
        e_end_line    = DATA(l_end_line)
    ).

    LOOP AT lt_read_report_source ASSIGNING FIELD-SYMBOL(<ls_line>)
      FROM l_start_line TO l_end_line.

      DATA(l_line_number) = sy-tabix.

      IF r_source_code_extract IS NOT INITIAL.
        r_source_code_extract = r_source_code_extract && cl_abap_char_utilities=>newline.
      ENDIF.

      FREE l_line.

      l_line = |Line { l_line_number }:|.

      IF l_line_number = i_line_number.

        l_line = repeat( val = '>' occ = ( strlen( l_line ) - 1 ) ).

        l_line = l_line && ':'.

      ENDIF.

      r_source_code_extract = |{ r_source_code_extract }{ l_line } { <ls_line> }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD _calculate_start_end.

    " If the total number of lines is less than or equal to the max lines,
    " the range is simply the entire file.
    IF i_lines <= me->_max_lines.
      e_start_line = 1.
      e_end_line = i_lines.
      RETURN.
    ENDIF.

    " Calculate how many lines to take before and after the cursor.
    " DIV performs integer division (it discards the remainder), which is
    " equivalent to floor().
    DATA(l_lines_before) = ( me->_max_lines - 1 ) DIV 2.
    DATA(l_lines_after)  = me->_max_lines - 1 - l_lines_before.

    " Calculate the initial ideal start and end lines.
    DATA(l_start_line) = i_cursor_line - l_lines_before.
    DATA(l_end_line)   = i_cursor_line + l_lines_after.

    " Adjust the range if it goes out of the file's boundaries.
    IF l_start_line < 1.
      " CASE 1: Cursor is near the beginning of the file.
      e_start_line = 1.
      e_end_line = me->_max_lines.
    ELSEIF l_end_line > i_lines.
      " CASE 2: Cursor is near the end of the file.
      e_end_line = i_lines.
      e_start_line = i_lines - me->_max_lines + 1.
    ELSE.
      " CASE 3: The ideal range is valid and within boundaries.
      e_start_line = l_start_line.
      e_end_line = l_end_line.
    ENDIF.

  ENDMETHOD.

  METHOD _parse_field_list.

    DATA: l_offset TYPE i,
          l_length TYPE i,
          l_value  TYPE string.

    "Each field consists of an ID (2 characters), the length of the value (3 digits) and the value
    DATA(l_total_length) = strlen( i_field_list ).

    WHILE l_offset + 5 <= l_total_length.

      DATA(l_id) = substring( val = i_field_list off = l_offset len = 2 ).
      DATA(l_length_text) = substring( val = i_field_list off = l_offset + 2 len = 3 ).

      IF l_id(1) = '%' OR NOT l_length_text CO '0123456789'.
        EXIT.
      ENDIF.

      l_length = l_length_text.
      l_offset = l_offset + 5.

      IF l_offset + l_length > l_total_length.
        EXIT.
      ENDIF.

      l_value = condense( substring( val = i_field_list off = l_offset len = l_length ) ).

      CASE l_id.
        WHEN 'FC'.
          ch_s_runtime_error-error_id = l_value.
        WHEN 'XC'.
          ch_s_runtime_error-exception = l_value.
        WHEN 'AP'.
          ch_s_runtime_error-program = l_value.
        WHEN 'AI'.
          ch_s_runtime_error-include = l_value.
        WHEN 'AL'.
          IF l_value IS NOT INITIAL AND l_value CO '0123456789'.
            ch_s_runtime_error-line = l_value.
          ENDIF.
      ENDCASE.

      l_offset = l_offset + l_length.

    ENDWHILE.

  ENDMETHOD.

  METHOD _get_id.

    r_id = |{ i_s_runtime_error-datum DATE = RAW }-{ i_s_runtime_error-uzeit TIME = RAW }-| &&
           |{ i_s_runtime_error-modno }-{ i_s_runtime_error-ahost }|.

  ENDMETHOD.

  METHOD _get_object_name.

    "Class pools: name of the class, filled with = up to 30 characters, and the suffix CP
    IF i_program+30(2) = 'CP'.
      r_object_name = |Class { replace( val = |{ i_program(30) }| sub = `=` with = `` occ = 0 ) }|.
    ELSE.
      r_object_name = |Program { i_program }|.
    ENDIF.

  ENDMETHOD.

  METHOD _matches_program.

    DATA(l_name) = |{ i_program }|.

    IF l_name CP i_pattern.
      r_matches = abap_true.
      RETURN.
    ENDIF.

    IF i_program+30(2) = 'CP'.

      l_name = replace( val = |{ i_program(30) }| sub = `=` with = `` occ = 0 ).

      r_matches = xsdbool( l_name CP i_pattern ).

    ENDIF.

  ENDMETHOD.

  METHOD _is_customer_program.

    r_is_customer = xsdbool( i_program CP 'Z*' OR i_program CP 'Y*'
                             OR i_program CP 'SAPLZ*' OR i_program CP 'SAPLY*'
                             OR i_program CP 'SAPMZ*' OR i_program CP 'SAPMY*' ).

  ENDMETHOD.

  METHOD _get_position_text.

    DATA l_method_name TYPE seocpdname.

    r_position_text = me->_get_object_name( i_program ).

    IF i_program+30(2) = 'CP' AND i_include+30(2) = 'CM'.

      me->_get_method_name_from_include(
        EXPORTING
          i_include     = i_include
        IMPORTING
          e_method_name = l_method_name ).

      IF l_method_name IS NOT INITIAL.

        "The line number counts from the METHOD statement, not from the beginning of the class
        r_position_text = |{ r_position_text }, method { l_method_name }, line { i_line } of the method (include { i_include })|.

        RETURN.

      ENDIF.

    ENDIF.

    r_position_text = |{ r_position_text }, include { i_include }, line { i_line } of the include|.

  ENDMETHOD.

  METHOD _get_source_section.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    DATA(l_source_code) = me->_get_source_code_extract( i_prog_name   = i_include
                                                        i_line_number = i_line ).

    IF l_source_code IS INITIAL.
      RETURN.
    ENDIF.

    r_source_section = |{ l_newline }{ i_title }{ l_newline }|.

    "The current source code is shown. It may have been changed after the runtime error
    SELECT SINGLE udat, utime
      FROM reposrc
      WHERE progname = @i_include
        AND r3state  = 'A'
      INTO @DATA(ls_changed).

    IF sy-subrc = 0 AND ( ls_changed-udat > i_date OR ( ls_changed-udat = i_date AND ls_changed-utime > i_time ) ).
      r_source_section = |{ r_source_section }WARNING: This source code was changed after the runtime error, | &&
                         |on { ls_changed-udat DATE = ISO } at { ls_changed-utime TIME = ISO }. | &&
                         |The marked line may be wrong and the error may already be corrected.{ l_newline }|.
    ENDIF.

    r_source_section = |{ r_source_section }{ l_source_code }{ l_newline }|.

  ENDMETHOD.

ENDCLASS.

