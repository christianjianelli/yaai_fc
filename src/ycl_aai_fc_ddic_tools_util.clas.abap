CLASS ycl_aai_fc_ddic_tools_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS determine_data_type
      IMPORTING
        i_data_type TYPE csequence
      EXPORTING
        e_data_type TYPE datatype_d
        e_error     TYPE string.

    METHODS get_built_in_types_supported
      RETURNING VALUE(r_response) TYPE string.

    METHODS get_built_in_types_response
      RETURNING VALUE(r_response) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ycl_aai_fc_ddic_tools_util IMPLEMENTATION.

  METHOD get_built_in_types_supported.
    r_response = me->get_built_in_types_response( ).
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The types: CHAR, NUMC, RAW and SSTRING require a length.|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The types: DEC, DECFLOAT, D16D, QUAN and CURR require a length and decimals, where decimals can be zero.|.
  ENDMETHOD.

  METHOD get_built_in_types_response.
    r_response = 'The ABAP built-in types supported are: CHAR, STRING (STRG), SSTRING (SSTR), RAW, RAWSTRING (RSTR), INT1, INT2, INT4, INT8, DEC, DECFLOAT (D16D), NUMC, DATS, TIMS, QUAN, UNIT, CURR, CUKY, FLTP, LANG, CLNT.'.
  ENDMETHOD.

  METHOD determine_data_type.

    CLEAR: e_data_type,
           e_error.

    DATA(l_data_type) = condense( to_upper( i_data_type ) ).

    CASE l_data_type.

      WHEN 'CHAR' OR
           'STRG' OR
           'RAW'  OR
           'RSTR' OR
           'SSTR' OR
           'INT1' OR
           'INT2' OR
           'INT4' OR
           'INT8' OR
           'DEC'  OR
           'D16D' OR
           'NUMC' OR
           'QUAN' OR
           'UNIT' OR
           'CURR' OR
           'CUKY' OR
           'DATS' OR
           'TIMS' OR
           'FLTP' OR
           'LANG' OR
           'CLNT'.

        e_data_type = l_data_type.

      WHEN 'STRING'.

        e_data_type = 'STRG'.

      WHEN 'RAWSTRING'.

        e_data_type = 'RSTR'.

      WHEN 'SSTRING'.

        e_data_type = 'SSTR'.

      WHEN 'DECFLOAT'.

        e_data_type = 'D16D'.

      WHEN OTHERS.

        e_error = me->get_built_in_types_supported( ).

        e_error = 'The data type ' && l_data_type && ' is not supported. ' && cl_abap_char_utilities=>newline && e_error.

        RETURN.

    ENDCASE.

  ENDMETHOD.

ENDCLASS.
