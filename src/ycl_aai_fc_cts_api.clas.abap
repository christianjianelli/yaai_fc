CLASS ycl_aai_fc_cts_api DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_oo_adt_classrun.

    METHODS create
      IMPORTING
                i_description              TYPE as4text
                i_request_category         TYPE trfunction DEFAULT 'K'
      RETURNING VALUE(r_transport_request) TYPE trkorr.

    METHODS read
      IMPORTING
        i_transport_request TYPE trkorr
      EXPORTING
        e_s_header          TYPE trwbo_request_header
        e_t_tasks           TYPE trwbo_request_headers
        e_t_objects         TYPE trwbo_t_e071.

    METHODS add_object
      IMPORTING
                i_transport_request TYPE trkorr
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

    TRY.

        DATA(lo_cts_api) = NEW cl_cts_rest_api_impl( ).

        lo_cts_api->if_cts_rest_api~get_request_and_tasks(
          EXPORTING
            iv_trkorr   = i_transport_request
          IMPORTING
            et_requests = e_t_tasks
        ).

        IF e_t_objects IS REQUESTED.

          LOOP AT e_t_tasks ASSIGNING FIELD-SYMBOL(<ls_request>).

            ls_request-h-trkorr = <ls_request>-trkorr.

            lo_cts_api->if_cts_rest_api~get_request_data(
              EXPORTING
                iv_read_headers    = abap_true
                iv_read_descr      = abap_true
                iv_read_objs       = abap_true
              CHANGING
                cs_request         = ls_request
            ).

            IF <ls_request>-trkorr = i_transport_request.
              e_s_header = ls_request-h.
            ENDIF.

            APPEND LINES OF ls_request-objects TO e_t_objects.

            CLEAR ls_request.

          ENDLOOP.

          SORT e_t_objects BY pgmid object obj_name.

          DELETE ADJACENT DUPLICATES FROM e_t_objects COMPARING pgmid object obj_name.

        ENDIF.

      CATCH cx_cts_rest_api_exception ##NO_HANDLER. " CTS REST API Exception

    ENDTRY.

  ENDMETHOD.

  METHOD add_object.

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

      CATCH cx_cts_rest_api_exception ##NO_HANDLER. " CTS REST API Exception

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

    r_success = abap_false.

    TRY.

        NEW cl_cts_rest_api_impl( )->if_cts_rest_api~sort_and_compress(
          EXPORTING
            iv_trkorr      = i_transport_request
          IMPORTING
            es_request     = DATA(ls_request)
        ).

        r_success = abap_true.

      CATCH cx_cts_rest_api_exception ##NO_HANDLER. " CTS REST API Exception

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

    DATA: lt_rng_pgmid  TYPE RANGE OF e071-pgmid,
          lt_rng_object TYPE RANGE OF e071-object.

    CLEAR e_transport_request.

    IF i_pgmid IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = i_pgmid ) TO lt_rng_pgmid.
    ENDIF.

    APPEND VALUE #( sign = 'I' option = 'EQ' low = i_object ) TO lt_rng_object.

    " Changes to a part of the object only are recorded as LIMU, e.g. the source code of a program (REPS)
    " or the definition of a dictionary object without its translations
    DATA(lt_parts) = SWITCH string_table( i_object
                       WHEN 'PROG' THEN VALUE #( ( `REPS` ) )
                       WHEN 'TABL' THEN VALUE #( ( `TABD` ) ( `TABT` ) )
                       WHEN 'TTYP' THEN VALUE #( ( `TTYD` ) )
                       WHEN 'DOMA' THEN VALUE #( ( `DOMD` ) )
                       WHEN 'DTEL' THEN VALUE #( ( `DTED` ) ) ).

    LOOP AT lt_parts INTO DATA(l_part).
      APPEND VALUE #( sign = 'I' option = 'EQ' low = l_part ) TO lt_rng_object.
    ENDLOOP.

    IF lt_parts IS NOT INITIAL AND lt_rng_pgmid IS NOT INITIAL.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = 'LIMU' ) TO lt_rng_pgmid.
    ENDIF.

    " Get current transport request from task assignment
    SELECT a~trkorr, a~pgmid, a~object, a~obj_name, b~trfunction, b~strkorr, c~trkorr AS transport_request
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      INNER JOIN e070 AS c
      ON b~strkorr = c~trkorr
      WHERE a~pgmid IN @lt_rng_pgmid
        AND a~object IN @lt_rng_object
        AND a~obj_name = @i_object_name
        AND c~trstatus = 'D'
      INTO TABLE @DATA(lt_transport_request).

    IF lt_transport_request IS NOT INITIAL.

      e_transport_request = lt_transport_request[ 1 ]-transport_request.

      RETURN.

    ENDIF.

    " Get current transport request from direct transport request assignment
    SELECT a~trkorr, a~pgmid, a~object, a~obj_name, b~trfunction, b~strkorr, b~trkorr AS transport_request
      FROM e071 AS a
      INNER JOIN e070 AS b
      ON a~trkorr = b~trkorr
      WHERE a~pgmid IN @lt_rng_pgmid
        AND a~object IN @lt_rng_object
        AND a~obj_name = @i_object_name
        AND b~trstatus = 'D'
      INTO TABLE @lt_transport_request.

    IF lt_transport_request IS NOT INITIAL.

      e_transport_request = lt_transport_request[ 1 ]-transport_request.

      RETURN.

    ENDIF.

  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.

    DATA l_response TYPE string.

    DATA(l_create) = abap_false.
    DATA(l_read) = abap_false.
    DATA(l_add_object) = abap_false.
    DATA(l_sort_and_compress) = abap_false.
    DATA(l_release)  = abap_false.
    DATA(l_get_current_transp_request) = abap_true.

    CASE abap_true.

      WHEN l_create.

        DATA(l_transport_request) = me->create(
          EXPORTING
            i_description       = 'Test API'
        ).

        l_response = l_transport_request.

      WHEN l_read.

        me->read(
          EXPORTING
            i_transport_request = 'NPLK900129'
          IMPORTING
            e_s_header          = DATA(ls_header)
            e_t_objects         = DATA(lt_objects)
        ).

        l_response = |{ ls_header-trkorr }  { ls_header-as4text } ( Number of objects: { lines( lt_objects ) })|.

      WHEN l_add_object.

        DATA lt_e071 TYPE trwbo_t_e071.

        lt_e071 = VALUE #( ( trkorr = 'NPLK900133'
                             pgmid = 'R3TR'
                             object = 'DOMA'
                             obj_name = 'ZDO_TEST_DDIF_DOMA_PUT3'
                             lockflag = 'X' ) ).

        me->add_object(
          EXPORTING
            i_transport_request = 'NPLK900133'
          CHANGING
            ch_t_e071           = lt_e071
*            ch_t_e071k          =
          RECEIVING
            r_success           = DATA(l_success)
        ).

        IF l_success = abap_true.
          l_response = 'Object was added to transport request'.
        ELSE.
          l_response = 'Object was NOT added to transport request'.
        ENDIF.

      WHEN l_sort_and_compress.

        l_success = me->sort_and_compress( 'NPLK900126' ).

        IF l_success = abap_true.
          l_response = 'Transport request/task sorted and compressed.'.
        ELSE.
          l_response = 'Transport request/task sort and compress failed.'.
        ENDIF.

      WHEN l_release.

        me->release(
          EXPORTING
            i_transport_request = 'NPLK900144'
            i_test_mode = abap_false
          IMPORTING
            e_released = l_success
            e_error = DATA(l_error)
        ).

        IF l_success = abap_true.
          l_response = 'Transport request/task NPLK900144 released.'.
        ELSE.
          l_response = 'Transport request/task NPLK900144 release failed.'.
          l_response = |{ l_response }{ cl_abap_char_utilities=>newline }{ l_error }|.
        ENDIF.

      WHEN l_get_current_transp_request.

        me->get_current_transport_request(
          EXPORTING
            i_object_name       = 'YDE_AAI_TASK_STATUS'
            i_pgmid             = 'R3TR'
            i_object            = 'DTEL'
          IMPORTING
            e_transport_request = l_transport_request
        ).

        out->write( l_transport_request ).

        me->get_current_transport_request(
          EXPORTING
            i_object_name       = 'ZDE_TEST_DDIF_DTEL_PUT3'
            i_pgmid             = 'LANG'
            i_object            = 'DTED'
          IMPORTING
            e_transport_request = l_transport_request
        ).

        out->write( l_transport_request ).

    ENDCASE.

    out->write( l_response ).

  ENDMETHOD.

ENDCLASS.
