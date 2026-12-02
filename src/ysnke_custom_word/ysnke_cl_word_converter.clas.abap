class ysnke_cl_word_converter definition
  public
  final
  create public.

  public section.
    methods constructor
      importing
        host   type string
        port   type i
        scheme type i default cl_http_client=>schemetype_https.
    methods convert
      importing
        docx       type xstring
      returning
        value(pdf) type xstring.
    methods swagger_url
      returning
        value(url) type string.
    methods openapi_json
      returning
        value(json) type string.
    methods get_error
      returning
        value(r) type string.

  private section.
    constants swagger_path type string value '/swagger-ui/'.
    constants pdf_signature type x length 5 value '255044462D'.
    constants contenttype_docx type string value 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'.

    data host type string.
    data service type string.
    data scheme type i.
    data configuration_error type string.
    data error type string.

    methods create_http
      returning
        value(http) type ref to ysnke_cl_http.
    methods document_uri
      importing
        location   type string
      returning
        value(uri) type string.
    methods cleanup
      importing
        uri type string.

endclass.


class ysnke_cl_word_converter implementation.

  method constructor.

    me->host = host.
    me->service = |{ port }|.
    me->scheme = scheme.

    if host is initial or port < 1 or port > 65535.
      configuration_error = 'A host and a port between 1 and 65535 are required'.
    elseif scheme ne cl_http_client=>schemetype_http and scheme ne cl_http_client=>schemetype_https.
      configuration_error = 'Only HTTP and HTTPS are supported'.
    endif.
    error = configuration_error.

  endmethod.


  method create_http.

    error = configuration_error.
    check error is initial.

    http = ysnke_cl_http=>create(
        host    = host
        service = service
        scheme  = scheme
    ).
    if http is not bound.
      error = 'Unable to create an HTTP client for the rendition server'.
    endif.

  endmethod.


  method document_uri.

    " document path extraction without host redirection
    find regex '^(https?://[^/]+)?/?rs/document/([A-Za-z0-9_.~%-]+)/?$'
      in location
      submatches data(origin) data(document_id).
    check sy-subrc eq 0.
    check document_id ne '.' and document_id ne '..'.

    uri = |/rs/document/{ document_id }|.

  endmethod.


  method convert.

    clear error.
    if docx is initial.
      error = 'The DOCX document is empty'.
    endif.
    check error is initial.

    data(http) = create_http( ).
    check http is bound.

    data(uri) = ``.
    http->perform_post(
        uri          = '/rs/upload'
        xbody        = docx
        content_type = contenttype_docx
    ).
    if http->get_status_code( ) >= 200 and http->get_status_code( ) <= 299.
      uri = document_uri( http->get_header( 'Location' ) ).
    endif.

    if http->get_error( ) is not initial.
      error = |Document upload failed: { http->get_error( ) }|.
    elseif uri is initial.
      error = 'Document upload returned no usable document Location; automatic cleanup is not possible'.
    else.
      " direct PDF response from conversion
      http->set_header( name = 'Accept' value = ysnke_cl_http=>contenttype_pdf ).
      if http->get_error( ) is initial.
        http->perform_put( |{ uri }/convert| ).
      endif.
      if http->get_error( ) is not initial.
        error = |Document conversion failed: { http->get_error( ) }|.
      else.
        pdf = http->get_data( ).
        if http->get_error( ) is not initial.
          error = |Unable to read the converted document: { http->get_error( ) }|.
          clear pdf.
        elseif pdf is initial.
          error = 'Conversion returned an empty PDF'.
        elseif xstrlen( pdf ) < 5.
          error = 'Conversion did not return a PDF document'.
          clear pdf.
        elseif pdf(5) ne pdf_signature.
          error = 'Conversion did not return a PDF document'.
          clear pdf.
        endif.
      endif.
    endif.

    " temporary document cleanup after upload
    cleanup( uri ).
    http->close( ).

  endmethod.


  method cleanup.

    check uri is not initial.

    data(cleanup_error) = ``.
    data(http) = ysnke_cl_http=>create(
        host    = host
        service = service
        scheme  = scheme
    ).
    if http is not bound.
      cleanup_error = 'Unable to create an HTTP client for cleanup'.
    else.
      " separate cleanup connection after transport errors
      http->perform_delete( uri ).
      cleanup_error = http->get_error( ).
      http->close( ).
    endif.

    check cleanup_error is not initial.
    if error is initial.
      error = |Temporary document cleanup failed ({ uri }): { cleanup_error }|.
    else.
      error = |{ error }; temporary document cleanup failed ({ uri }): { cleanup_error }|.
    endif.

  endmethod.


  method get_error.

    r = error.

  endmethod.


  method swagger_url.

    check configuration_error is initial.

    data(protocol) = cond string(
        when scheme = cl_http_client=>schemetype_http then 'http'
        else 'https'
    ).
    url = |{ protocol }://{ host }:{ service }{ swagger_path }|.

  endmethod.


  method openapi_json.

    data(http) = create_http( ).
    check http is bound.

    http->set_header( name = 'Accept' value = ysnke_cl_http=>contenttype_json ).
    if http->get_error( ) is initial.
      http->perform_get( '/openapi' ).
    endif.
    if http->get_error( ) is initial.
      json = http->get_text( ).
      if http->get_error( ) is not initial.
        error = |Unable to read OpenAPI: { http->get_error( ) }|.
        clear json.
      elseif json is initial.
        error = 'The OpenAPI response is empty'.
      endif.
    else.
      error = |Unable to retrieve OpenAPI: { http->get_error( ) }|.
    endif.
    http->close( ).

  endmethod.


endclass.



