class ysnke_cl_gate_word definition
  public
  inheriting from ysnke_cl_gate_document
  create public.

  public section.

    methods view
        redefinition.

  protected section.
  private section.
endclass.



class ysnke_cl_gate_word implementation.


  method view.

    " documentId in Dokumentschlüssel aufsplitten
    split_document_id( ).

    " Document Content über die API beziehen
    data doc_api type ref to cl_ishmed_doc_api.
    try.

        cl_ishmed_doc_api=>load(
          exporting
            is_doc_key  = dockey
          importing
            er_instance = doc_api
        ).
        check doc_api is bound.

        " funktioniert (soweit) auch mit leeren Metadaten
        data(doc_format) = value rn2doccontent_meta( ).

        " Content beziehen
        data(doc_content) = doc_api->get_content( doc_format ).

        " unterstützt wird nur das Word Format
        data(fmnt) = doc_content->get_content_format( ).
        check fmnt eq if_ishmed_doc_constants=>co_format_wordcontainer.

        doc_content->get_mime_type( importing e_mime_complete = data(mime_type) ).
        check mime_type eq 'application/msword'.

        " das Word Dokument laden
        data docx type xstring.
        doc_content->get_content( changing c_content_data = docx ).
        check docx is not initial.

        " jetzt kann die Konvertierung in PDF erfolgen
        data(converter) = new ysnke_cl_word_converter(
            host = 'ifwap0536.ad.klinik.uni-ulm.de'
            port = 8193
        ).
        xresponse = converter->convert( docx ).

        if xresponse is initial.
          " Fehler melden
          build_error_response( converter->get_error( ) ).
        else.
          " wir haben ein PDF
          contenttype = ysnke_cl_http=>contenttype_pdf.
        endif.

      catch cx_ish_static_handler into data(x_static).
        build_error_response( error = `Document rendering error` x_static = x_static ).
      catch cx_root into data(x_root).
        build_error_response( error = `Document rendering error` x_root = x_root ).
    endtry.

    if doc_api is bound.
      doc_api->destroy( ).
    endif.

    " Zugriff protokollieren
    config->log_gate_access( handler = me dockey = dockey ).

  endmethod.


endclass.


