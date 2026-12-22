CLASS ycl_aai_fc_transport_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS: mc_workbench           TYPE c LENGTH 1 VALUE 'K',
               mc_customizing         TYPE c LENGTH 1 VALUE 'W',
               mc_transport_of_copies TYPE c LENGTH 1 VALUE 'T'.

    METHODS create
      IMPORTING
                i_description      TYPE as4text
                i_request_category TYPE yde_aai_fc_transp_req_categ OPTIONAL
      RETURNING VALUE(r_response)  TYPE string.

    METHODS read
      IMPORTING
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS search
      IMPORTING
                i_username            TYPE uname OPTIONAL
                i_modifiable          TYPE abap_bool
                i_released            TYPE abap_bool
                i_workbench           TYPE abap_bool
                i_customizing         TYPE abap_bool
                i_transport_of_copies TYPE abap_bool
                i_description         TYPE as4text OPTIONAL
      RETURNING VALUE(r_response)     TYPE string.

    METHODS change_description
      IMPORTING
                i_transport_request TYPE yde_aai_fc_transport_request
                i_description       TYPE as4text
      RETURNING VALUE(r_response)   TYPE string.

    METHODS release
      IMPORTING
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

    METHODS get_current_transport_request
      IMPORTING
                i_object_type     TYPE e071-object
                i_object_name     TYPE e071-obj_name
      RETURNING VALUE(r_response) TYPE string.

    METHODS add_objects_to_copies
      IMPORTING
                i_transport_of_copies TYPE yde_aai_fc_transport_request
                i_source              TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)     TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.



CLASS ycl_aai_fc_transport_tools IMPLEMENTATION.


  METHOD change_description.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    DATA(l_success) = lo_cts_api->change_request_description(
      EXPORTING
        i_transport_request = l_transport_request
        i_description       = CONV #( i_description )
    ).

    IF l_success = abap_true.
      r_response = |Transport request { l_transport_request } description changed.|.
    ELSE.
      r_response = |Transport request { l_transport_request } description not changed.|.
    ENDIF.

  ENDMETHOD.


  METHOD create.

    DATA l_transport_request TYPE trkorr.

    CLEAR r_response.

    DATA(l_transport_request_category) = to_upper( i_request_category ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    CASE l_transport_request_category.

      WHEN me->mc_workbench.

        l_transport_request = lo_cts_api->create(
          EXPORTING
            i_description = i_description
        ).

      WHEN me->mc_customizing.

        l_transport_request = lo_cts_api->create(
                                i_description = i_description
                                i_request_category = me->mc_customizing
                              ).

      WHEN mc_transport_of_copies.

        l_transport_request = lo_cts_api->create(
                                i_description = i_description
                                i_request_category = me->mc_transport_of_copies
                              ).

      WHEN OTHERS.

        l_transport_request = lo_cts_api->create(
          EXPORTING
            i_description = i_description
        ).

        l_transport_request_category = me->mc_workbench.

    ENDCASE.

    IF l_transport_request IS INITIAL.
      r_response = 'An error occurred while creating the transport request.'.
      RETURN.
    ENDIF.

    r_response = |Transport request { l_transport_request } category { l_transport_request_category } created successfully.|.

  ENDMETHOD.

  METHOD read.

    DATA l_transport_request_category TYPE string.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.

      r_response = |The transport request { l_transport_request } is invalid.|.

      RETURN.

    ENDIF.

    lo_cts_api->read(
      EXPORTING
        i_transport_request = l_transport_request
      IMPORTING
        e_s_header          = DATA(ls_header)
        e_t_objects         = DATA(lt_objects)
    ).

    DATA(l_status) = COND string( WHEN ls_header-trstatus = 'D' THEN 'Modifiable' ELSE 'Released' ).

    DATA(l_user) = CONV string( ls_header-as4user ).

    IF sy-uname = ls_header-as4user.
      l_user = |{ l_user } (the current username you are logged in as)|.
    ENDIF.

    CASE ls_header-trfunction.

      WHEN me->mc_workbench.

        l_transport_request_category = 'Workbench' ##NO_TEXT.

      WHEN me->mc_customizing.

        l_transport_request_category = 'Customizing' ##NO_TEXT.

      WHEN me->mc_transport_of_copies.

        l_transport_request_category = 'Transport of Copies' ##NO_TEXT.

    ENDCASE.

    r_response = |Transport request: { l_transport_request }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Category: { ls_header-trfunction } ({ l_transport_request_category })|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Description: { ls_header-as4text }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Status: { l_status }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Owner (username): { l_user }|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }Objects:|.

    LOOP AT lt_objects ASSIGNING FIELD-SYMBOL(<ls_object>).

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline } - { <ls_object>-pgmid } { <ls_object>-object } { <ls_object>-obj_name }|.

      IF <ls_object>-lang IS NOT INITIAL.
        r_response = |{ r_response } (language { <ls_object>-lang })|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.


  METHOD release.

    DATA(l_transport_request) = i_transport_request.

    l_transport_request = condense( to_upper( l_transport_request ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    IF lo_cts_api->is_valid( l_transport_request ) = abap_false.
      r_response = |The transport request { l_transport_request } is invalid.|.
      RETURN.
    ENDIF.

    lo_cts_api->release(
      EXPORTING
        i_transport_request    = l_transport_request
        i_test_mode            = abap_false
        i_ignore_locks         = abap_true
      IMPORTING
        e_released             = DATA(l_released)
        e_error                = DATA(l_error)
    ).

    IF l_released = abap_true.
      r_response = |Transport request { l_transport_request } released.|.
    ELSE.
      r_response = |Transport request { l_transport_request } not released. Error: { l_error }.|.
    ENDIF.

  ENDMETHOD.


  METHOD search.

    DATA: lt_trstatus   TYPE RANGE OF e070-trstatus,
          lt_trfunction TYPE RANGE OF e070-trfunction.

    DATA: l_username TYPE syst-uname,
          l_type     TYPE string,
          l_status   TYPE string.

    CLEAR r_response.

    l_username = sy-uname.

    IF i_username IS NOT INITIAL.
      l_username = to_upper( condense( i_username ) ).
    ENDIF.

    APPEND VALUE #( sign = 'I' option = 'EQ' low = '?' ) TO lt_trstatus.
    APPEND VALUE #( sign = 'I' option = 'EQ' low = '?' ) TO lt_trfunction.

    IF i_modifiable = abap_true.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'D' ) TO lt_trstatus.
    ENDIF.

    IF i_released = abap_true.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'R' ) TO lt_trstatus.
    ENDIF.

    IF i_workbench = abap_true.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'K' ) TO lt_trfunction.
    ENDIF.

    IF i_customizing = abap_true.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'W' ) TO lt_trfunction.
    ENDIF.

    IF i_transport_of_copies = abap_true.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'T' ) TO lt_trfunction.
    ENDIF.

    SELECT a~trkorr, b~as4text, a~trfunction, a~trstatus
      FROM e070 AS a
      LEFT OUTER JOIN e07t AS b
      ON a~trkorr = b~trkorr
      AND b~langu = @sy-langu
      WHERE a~as4user = @l_username
        AND a~trfunction IN @lt_trfunction
        AND a~trstatus IN @lt_trstatus
      INTO TABLE @DATA(lt_transport_requests).

    IF sy-subrc <> 0.
      r_response = 'No transport request found.'.
      RETURN.
    ENDIF.

    DATA(l_description) = i_description.

    IF l_description IS NOT INITIAL.
      l_description = |*{ l_description }*|.
    ENDIF.

    LOOP AT lt_transport_requests ASSIGNING FIELD-SYMBOL(<ls_transport_request>).

      IF l_description IS NOT INITIAL.
        IF NOT <ls_transport_request>-as4text CP l_description.
          CONTINUE.
        ENDIF.
      ENDIF.

      l_type = COND #( WHEN <ls_transport_request>-trfunction = 'K'
                       THEN 'Workbench'
                       WHEN <ls_transport_request>-trfunction = 'W'
                       THEN 'Customizing'
                       WHEN <ls_transport_request>-trfunction = 'T'
                       THEN 'Transport of copies'
                       ELSE space ).

      l_status = COND #( WHEN <ls_transport_request>-trstatus = 'D'
                         THEN 'Modifiable'
                         ELSE 'Released' ).

      r_response = |{ r_response }{ cl_abap_char_utilities=>newline }|.
      r_response = |{ r_response }Transport Request: { <ls_transport_request>-trkorr }, Type: { l_type }, Status: { l_status }, Description: { <ls_transport_request>-as4text } |.

    ENDLOOP.

    IF r_response IS INITIAL.
      r_response = 'No transport request found.'.
      RETURN.
    ENDIF.

    r_response = 'Here is the list of the modifiable transport requests found:' && r_response.

  ENDMETHOD.

  METHOD get_current_transport_request.

    DATA(l_object_name) = i_object_name.
    DATA(l_object_type) = i_object_type.

    l_object_name = to_upper( condense( l_object_name ) ).
    l_object_type = to_upper( condense( l_object_type ) ).

    NEW ycl_aai_fc_cts_api( )->get_current_transport_request(
      EXPORTING
        i_object_name       = l_object_name
        i_object            = l_object_type
      IMPORTING
        e_transport_request = DATA(l_transport_request)
    ).

    IF l_transport_request IS INITIAL.
      r_response = |No modifiable transport request found for { l_object_type } { l_object_name }.|.
    ELSE.
      r_response = l_transport_request.
    ENDIF.

  ENDMETHOD.

  METHOD add_objects_to_copies.

    DATA: l_success       TYPE abap_bool,
          l_objects_count TYPE i,
          l_keys_count    TYPE i,
          l_compressed    TYPE abap_bool,
          l_error         TYPE string.

    DATA(l_target) = CONV trkorr( condense( to_upper( i_transport_of_copies ) ) ).
    DATA(l_source) = CONV trkorr( condense( to_upper( i_source ) ) ).

    DATA(lo_cts_api) = NEW ycl_aai_fc_cts_api( ).

    " Target: modifiable transport of copies owned by the current user
    IF lo_cts_api->is_valid( l_target ) = abap_false.
      r_response = |The transport request { l_target } is invalid. It must exist, be modifiable and belong to the current user.|.
      RETURN.
    ENDIF.

    SELECT SINGLE trfunction
      FROM e070
      WHERE trkorr = @l_target
      INTO @DATA(l_target_function).

    IF l_target_function <> me->mc_transport_of_copies.
      r_response = |The transport request { l_target } is not a transport of copies.|.
      RETURN.
    ENDIF.

    " Source: any transport request (workbench, customizing, transport of copies) or task
    SELECT SINGLE trfunction, strkorr
      FROM e070
      WHERE trkorr = @l_source
      INTO @DATA(ls_source).

    IF sy-subrc <> 0.
      r_response = |The transport request or task { l_source } does not exist.|.
      RETURN.
    ENDIF.

    IF ls_source-strkorr IS INITIAL
       AND ls_source-trfunction <> me->mc_workbench
       AND ls_source-trfunction <> me->mc_customizing
       AND ls_source-trfunction <> me->mc_transport_of_copies.
      r_response = |The transport request { l_source } is not a workbench, customizing or transport of copies request.|.
      RETURN.
    ENDIF.

    IF l_source = l_target.
      r_response = |The source and the target transport request must be different.|.
      RETURN.
    ENDIF.

    l_success = lo_cts_api->copy_objects(
      EXPORTING
        i_source        = l_source
        i_target        = l_target
      IMPORTING
        e_objects_count = l_objects_count
        e_keys_count    = l_keys_count
        e_compressed    = l_compressed
        e_error         = l_error
    ).

    IF l_success = abap_false.
      r_response = |Objects of { l_source } not added to { l_target }. Error: { l_error }|.
      RETURN.
    ENDIF.

    r_response = |{ l_objects_count } object entries and { l_keys_count } table key entries of { l_source } added to the transport of copies { l_target }.|.

    IF l_compressed = abap_true.
      r_response = |{ r_response } The transport of copies was sorted and compressed.|.
    ELSE.
      r_response = |{ r_response } The transport of copies could not be sorted and compressed. Error: { l_error }|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
