CLASS ycl_aai_fc_cts_api DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS create
      IMPORTING
                i_description              TYPE as4text
                i_request_category         TYPE trfunction DEFAULT 'K'
      RETURNING VALUE(r_transport_request) TYPE trkorr.

    METHODS read
      IMPORTING
        i_transport_request TYPE trkorr
        i_compress          TYPE abap_bool DEFAULT abap_true
      EXPORTING
        e_s_header          TYPE trwbo_request_header
        e_t_tasks           TYPE trwbo_request_headers
        e_t_objects         TYPE trwbo_t_e071
        e_t_keys            TYPE trwbo_t_e071k.

    METHODS add_object
      IMPORTING
                i_transport_request TYPE trkorr
      EXPORTING
                e_error             TYPE string
      CHANGING
                ch_t_e071           TYPE trwbo_t_e071
                ch_t_e071k          TYPE trwbo_t_e071k OPTIONAL
      RETURNING VALUE(r_success)    TYPE abap_bool.

    METHODS is_valid
      IMPORTING
                i_order           TYPE trkorr
      RETURNING VALUE(r_is_valid) TYPE abap_bool.

    METHODS insert_object
      IMPORTING
        i_s_object          TYPE ko200
        i_object_class      TYPE csequence
        i_package           TYPE devclass
        i_language          TYPE spras
      EXPORTING
        e_transport_request TYPE trkorr
        e_task              TYPE trkorr
        e_inserted          TYPE abap_bool.

    METHODS sort_and_compress
      IMPORTING
                i_transport_request TYPE trkorr
      EXPORTING
                e_error             TYPE string
      RETURNING VALUE(r_success)    TYPE abap_bool.

    METHODS change_request_description
      IMPORTING
                i_transport_request TYPE trkorr
                i_description       TYPE string
      RETURNING VALUE(r_success)    TYPE abap_bool.

    METHODS release
      IMPORTING
        i_transport_request TYPE trkorr
        i_test_mode         TYPE abap_bool DEFAULT abap_false
        i_ignore_locks      TYPE abap_bool DEFAULT abap_true
      EXPORTING
        e_released          TYPE abap_bool
        e_task_released     TYPE abap_bool
        e_error             TYPE string.

    METHODS get_current_transport_request
      IMPORTING
        i_object_name       TYPE csequence
        i_pgmid             TYPE e071-pgmid OPTIONAL
        i_object            TYPE e071-object
      EXPORTING
        e_transport_request TYPE trkorr.

    METHODS copy_objects
      IMPORTING
        i_source         TYPE trkorr
        i_target         TYPE trkorr
      EXPORTING
        e_objects_count  TYPE i
        e_keys_count     TYPE i
        e_compressed     TYPE abap_bool
        e_error          TYPE string
      RETURNING VALUE(r_success) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ycl_aai_fc_cts_api IMPLEMENTATION.

  METHOD create.

    CLEAR r_transport_request.

    TRY.

        r_transport_request = NEW cl_cts_rest_api_impl( )->if_cts_rest_api~create_request(
          EXPORTING
            iv_description      = i_description                   " Short Description of Repository Objects
            iv_request_category = i_request_category              " Type of Request/Task
            it_users            = VALUE #( ( user = sy-uname      " Tasks for Users
                                             type = 'S' ) ) ).

      CATCH cx_cts_rest_api_exception ##NO_HANDLER. " CTS REST API Exception

    ENDTRY.

  ENDMETHOD.

  METHOD read.

    DATA ls_request TYPE trwbo_request.

    CLEAR: e_s_header, e_t_tasks, e_t_objects, e_t_keys.

    TRY.

        DATA(lo_cts_api) = NEW cl_cts_rest_api_impl( ).

        lo_cts_api->if_cts_rest_api~get_request_and_tasks(
          EXPORTING
            iv_trkorr   = i_transport_request
          IMPORTING
            et_requests = e_t_tasks
        ).

        IF e_t_objects IS REQUESTED OR e_t_keys IS REQUESTED.

          LOOP AT e_t_tasks ASSIGNING FIELD-SYMBOL(<ls_request>).

            ls_request-h-trkorr = <ls_request>-trkorr.

            lo_cts_api->if_cts_rest_api~get_request_data(
              EXPORTING
                iv_read_headers    = abap_true
                iv_read_descr      = abap_true
                iv_read_objs       = abap_true
                iv_read_objs_keys  = xsdbool( e_t_keys IS REQUESTED )
              CHANGING
                cs_request         = ls_request
            ).

            IF <ls_request>-trkorr = i_transport_request.
              e_s_header = ls_request-h.
            ENDIF.

            APPEND LINES OF ls_request-objects TO e_t_objects.
            APPEND LINES OF ls_request-keys TO e_t_keys.

            CLEAR ls_request.

          ENDLOOP.

          IF i_compress = abap_true.

            " Language entries (LANG) of the same object differ only in the language
            SORT e_t_objects BY pgmid object obj_name lang.

            DELETE ADJACENT DUPLICATES FROM e_t_objects COMPARING pgmid object obj_name lang.

          ENDIF.

        ENDIF.

      CATCH cx_cts_rest_api_exception ##NO_HANDLER. " CTS REST API Exception

    ENDTRY.

  ENDMETHOD.

  METHOD add_object.

    CLEAR e_error.

    r_success = abap_false.

    TRY.

        NEW cl_cts_rest_api_impl( )->if_cts_rest_api~add_object_to_request(
          EXPORTING
            iv_trkorr = i_transport_request
          CHANGING
            ct_e071   = ch_t_e071[]
            ct_e071k  = ch_t_e071k[]
        ).

        r_success = abap_true.

      CATCH cx_cts_rest_api_exception INTO DATA(lo_ex). " CTS REST API Exception

        e_error = lo_ex->get_text( ).

    ENDTRY.

  ENDMETHOD.

  METHOD insert_object.

    DATA l_use_korrnum_immediatedly TYPE abap_bool.

    CLEAR: e_inserted.

    DO 2 TIMES.

      CALL FUNCTION 'RS_CORR_INSERT'
        EXPORTING
          object                   = |{ i_s_object-object }{ i_s_object-obj_name }|
          object_class             = i_object_class
          devclass                 = i_package
          master_language          = i_language
          korrnum                  = i_s_object-trkorr
          use_korrnum_immediatedly = l_use_korrnum_immediatedly
          mode                     = 'INSERT'
          global_lock              = abap_true
          suppress_dialog          = abap_true
        IMPORTING
          ordernum                 = e_transport_request
          korrnum                  = e_task
        EXCEPTIONS
          cancelled                = 1
          permission_failure       = 2
          unknown_objectclass      = 3
          OTHERS                   = 4.

      IF sy-subrc = 0.
        e_inserted = abap_true.
        EXIT.
      ENDIF.

      l_use_korrnum_immediatedly = abap_true.

    ENDDO.

  ENDMETHOD.

  METHOD is_valid.

    SELECT SINGLE @abap_true
      FROM e070
      WHERE trkorr = @i_order
        AND trstatus = 'D'        "Modifiable
        AND as4user = @sy-uname
      INTO @r_is_valid.

  ENDMETHOD.

  METHOD sort_and_compress.

    CLEAR e_error.

    r_success = abap_false.

    TRY.

        NEW cl_cts_rest_api_impl( )->if_cts_rest_api~sort_and_compress(
          EXPORTING
            iv_trkorr      = i_transport_request
          IMPORTING
            es_request     = DATA(ls_request)
        ).

        r_success = abap_true.

      CATCH cx_cts_rest_api_exception INTO DATA(lo_ex). " CTS REST API Exception

        e_error = lo_ex->get_text( ).

    ENDTRY.

  ENDMETHOD.

  METHOD change_request_description.

    DATA lo_ex_cts_rest_api TYPE REF TO cx_cts_rest_api_exception.

    r_success = abap_false.

    TRY.

        NEW cl_cts_rest_api_impl( )->if_cts_rest_api~change_request_description(
          EXPORTING
            iv_trkorr      = i_transport_request
            iv_description = CONV #( i_description )
        ).

        r_success = abap_true.

      CATCH cx_cts_rest_api_exception. " CTS REST API Exception

        r_success = abap_false.

    ENDTRY.

  ENDMETHOD.

  METHOD release.

    DATA lo_ex_cts_rest_api TYPE REF TO cx_cts_rest_api_exception.

    CLEAR e_error.

    e_released = abap_false.
    e_task_released = abap_false.

    me->read(
      EXPORTING
        i_transport_request = i_transport_request
      IMPORTING
        e_s_header = DATA(ls_header)
        e_t_tasks  = DATA(lt_tasks)
    ).

    SORT lt_tasks DESCENDING. " Release tasks first

    LOOP AT lt_tasks ASSIGNING FIELD-SYMBOL(<ls_task>).
      me->sort_and_compress( <ls_task>-trkorr ).
    ENDLOOP.

    LOOP AT lt_tasks ASSIGNING <ls_task>.

      TRY.

          NEW cl_cts_rest_api_impl( )->if_cts_rest_api~release(
            EXPORTING
              iv_trkorr               = <ls_task>-trkorr
              iv_simulation           = i_test_mode
              iv_ignore_locks         = i_ignore_locks
*              iv_ignore_objects_check = i_ignore_objects_check
            IMPORTING
              et_messages   = DATA(lt_messages)
          ).

          e_released = abap_true.

          <ls_task>-trstatus = abap_true.

        CATCH cx_cts_rest_api_release_fail    " Error when releasing request or task
              cx_cts_rest_api_obj_lock_displ  " Ignorable errors when attempting to lock objects
              cx_cts_rest_api_obj_lock_error  " Lock error
              cx_cts_rest_api_inac_obj_error  " Inactive object error
              cx_cts_rest_api_crit_obj_error  " Critical object check error
              cx_cts_rest_api_disp_obj_error  " Non-critical object check error
              cx_cts_rest_api_req_cons_error  " Request is not consistent
              cx_cts_rest_api_obchk_obsolete  " Object check is not up-to-date
              cx_cts_rest_api_exception       " CTS REST API Exception
            INTO lo_ex_cts_rest_api.

          e_released = abap_false.

          EXIT.

      ENDTRY.

    ENDLOOP.

    IF lo_ex_cts_rest_api IS BOUND.

      DATA(l_error) = lo_ex_cts_rest_api->get_text( ).

      e_error = l_error.

      READ TABLE lt_tasks TRANSPORTING NO FIELDS
        WITH KEY trstatus = abap_true.

      IF sy-subrc = 0.
        e_task_released = abap_true.
      ENDIF.

      LOOP AT lt_messages ASSIGNING FIELD-SYMBOL(<ls_message>).

        MESSAGE ID <ls_message>-msgid
          TYPE <ls_message>-msgty
          NUMBER <ls_message>-msgno
          WITH <ls_message>-msgv1 <ls_message>-msgv2 <ls_message>-msgv3 <ls_message>-msgv4
          INTO DATA(l_message).

        IF l_message <> l_error.

          e_error = |{ e_error }{ cl_abap_char_utilities=>newline }{ l_message }|.

        ENDIF.

      ENDLOOP.

    ENDIF.

  ENDMETHOD.

  METHOD get_current_transport_request.

    DATA: lt_rng_pgmid        TYPE RANGE OF e071-pgmid,
          lt_rng_object       TYPE RANGE OF e071-object,
          lt_rng_message_name TYPE RANGE OF e071-obj_name.

    DATA l_message_object TYPE e071-object.

    CLEAR e_transport_request.

    IF i_pgmid IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = i_pgmid ) TO lt_rng_pgmid.
    ENDIF.

    APPEND VALUE #( sign = 'I' option = 'EQ' low = i_object ) TO lt_rng_object.

    " Changes to a part of the object only are recorded as LIMU, e.g. the source code (REPS) or the text
    " elements (REPT) of a program or the definition of a dictionary object without its translations
    DATA(lt_parts) = SWITCH string_table( i_object
                       WHEN 'PROG' THEN VALUE #( ( `REPS` ) ( `REPT` ) )
                       WHEN 'TABL' THEN VALUE #( ( `TABD` ) ( `TABT` ) )
                       WHEN 'TTYP' THEN VALUE #( ( `TTYD` ) )
                       WHEN 'DOMA' THEN VALUE #( ( `DOMD` ) )
                       WHEN 'DTEL' THEN VALUE #( ( `DTED` ) )
                       WHEN 'MSAG' THEN VALUE #( ( `MSAD` ) ) ).

    LOOP AT lt_parts INTO DATA(l_part).
      APPEND VALUE #( sign = 'I' option = 'EQ' low = l_part ) TO lt_rng_object.
    ENDLOOP.

    IF lt_parts IS NOT INITIAL AND lt_rng_pgmid IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'LIMU' ) TO lt_rng_pgmid.
    ENDIF.

    " Translations of the text elements of a program are recorded as LANG REPT
    IF i_object = 'PROG' AND lt_rng_pgmid IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'LANG' ) TO lt_rng_pgmid.
    ENDIF.

    " Single messages are recorded with the name of the message class followed by the three digits of the
    " message number. For all other object types the object is initial, so that nothing is found
    IF i_object = 'MSAG'.
      l_message_object = 'MESS'.
    ENDIF.

    APPEND VALUE #( sign = 'I' option = 'CP' low = |{ i_object_name }+++| ) TO lt_rng_message_name.

    " Get current transport request from task assignment
    SELECT a~trkorr, a~pgmid, a~object, a~obj_name, b~trfunction, b~strkorr, c~trkorr AS transport_request
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      INNER JOIN e070 AS c
      ON b~strkorr = c~trkorr
      WHERE ( ( a~pgmid IN @lt_rng_pgmid
            AND a~object IN @lt_rng_object
            AND a~obj_name = @i_object_name )
           OR ( a~pgmid = 'LIMU'
            AND a~object = @l_message_object
            AND a~obj_name IN @lt_rng_message_name ) )
        AND c~trstatus = 'D'
      INTO TABLE @DATA(lt_transport_request).

    " Translations (LANG) do not lock the object, so that other entries have priority
    SORT lt_transport_request STABLE BY pgmid DESCENDING.

    IF lt_transport_request IS NOT INITIAL.

      e_transport_request = lt_transport_request[ 1 ]-transport_request.

      RETURN.

    ENDIF.

    " Get current transport request from direct transport request assignment
    SELECT a~trkorr, a~pgmid, a~object, a~obj_name, b~trfunction, b~strkorr, b~trkorr AS transport_request
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      WHERE ( ( a~pgmid IN @lt_rng_pgmid
            AND a~object IN @lt_rng_object
            AND a~obj_name = @i_object_name )
           OR ( a~pgmid = 'LIMU'
            AND a~object = @l_message_object
            AND a~obj_name IN @lt_rng_message_name ) )
        AND b~trstatus = 'D'
      INTO TABLE @lt_transport_request.

    " Translations (LANG) do not lock the object, so that other entries have priority
    SORT lt_transport_request STABLE BY pgmid DESCENDING.

    IF lt_transport_request IS NOT INITIAL.

      e_transport_request = lt_transport_request[ 1 ]-transport_request.

      RETURN.

    ENDIF.

  ENDMETHOD.

  METHOD copy_objects.

    CLEAR: e_objects_count, e_keys_count, e_compressed, e_error.

    r_success = abap_false.

    me->read(
      EXPORTING
        i_transport_request = i_source
        i_compress          = abap_false
      IMPORTING
        e_t_objects         = DATA(lt_e071)
        e_t_keys            = DATA(lt_e071k)
    ).

    " Comment entries (e.g. CORR RELE) are not transportable objects
    DELETE lt_e071 WHERE pgmid = 'CORR'.

    IF lt_e071 IS INITIAL.
      e_error = |No objects found in { i_source }.|.
      RETURN.
    ENDIF.

    LOOP AT lt_e071 ASSIGNING FIELD-SYMBOL(<ls_e071>).
      <ls_e071>-trkorr = i_target.
      CLEAR: <ls_e071>-as4pos, <ls_e071>-lockflag.
    ENDLOOP.

    " Remove exact duplicates only (e.g. the same entry in several tasks). Entries that differ in any
    " other field, such as the language of LANG entries or the object function, are all kept.
    SORT lt_e071.
    DELETE ADJACENT DUPLICATES FROM lt_e071 COMPARING ALL FIELDS.

    LOOP AT lt_e071k ASSIGNING FIELD-SYMBOL(<ls_e071k>).
      <ls_e071k>-trkorr = i_target.
      CLEAR <ls_e071k>-as4pos.
    ENDLOOP.

    SORT lt_e071k.
    DELETE ADJACENT DUPLICATES FROM lt_e071k COMPARING ALL FIELDS.

    e_objects_count = lines( lt_e071 ).
    e_keys_count = lines( lt_e071k ).

    IF me->add_object(
         EXPORTING
           i_transport_request = i_target
         IMPORTING
           e_error             = e_error
         CHANGING
           ch_t_e071           = lt_e071
           ch_t_e071k          = lt_e071k ) = abap_false.
      RETURN.
    ENDIF.

    r_success = abap_true.

    e_compressed = me->sort_and_compress(
      EXPORTING
        i_transport_request = i_target
      IMPORTING
        e_error             = e_error
    ).

  ENDMETHOD.

ENDCLASS.
