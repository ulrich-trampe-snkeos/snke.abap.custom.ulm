class ysnke_cl_gate_medat definition
  public
  inheriting from ysnke_cl_gate_document
  final
  create public.

  public section.
    methods view redefinition.

endclass.


class ysnke_cl_gate_medat implementation.


  method view.

    split_document_id( ).
    check dockey-dokar is not initial and dockey-doknr is not initial.

    data(document_data) = ysnke_cl_document=>select_single( dockey = dockey ).
    check document_data is not initial.

    zcl_medat_services=>ist_dokument_laborbefund(
      exporting
        im_dokar  = document_data-dokar
      importing
        ex_ist_lb = data(is_lab_document)
    ).
    check is_lab_document is not initial.

    data(document) = ysnke_cl_document=>construct( sdoc = document_data ).
    check document->check_authorized_viewing( uname = user_id ) eq abap_true.

    data(docinfo) = document->get_docinfo( ).
    data(url) = ysnke_cl_medat_url=>build_document_url(
        uname = user_id
        einri = document_data-einri
        path  = docinfo-filep
    ).
    if url is initial.
      build_error_response( `MEDAT document URL unavailable` ).
      exit.
    endif.

    config->log_gate_access( handler = me dockey = dockey ).
    build_redirect_response( escape( val = url format = cl_abap_format=>e_xss_ml ) ).

  endmethod.


endclass.


