class ysnke_cl_medat_url definition
  public
  final
  create private.

  public section.
    class-methods build_url
      importing
        uname type xubname
        einri type einri
        patnr type patnr
        falnr type falnr optional
      returning
        value(url) type string.
    class-methods build_document_url
      importing
        uname       type xubname
        einri       type einri
        path        type draw-filep
      returning
        value(url)  type string.

  private section.
    constants lab_filter type c length 7 value '1,2,3,3'.

    class-methods read_connection
      importing
        einri type einri
      returning
        value(connection) type znmedat_user.
    class-methods read_fziff
      importing
        einri type einri
        falnr type falnr
      returning
        value(fziff) type nfal-fziff.
    class-methods build_parameters
      importing
        einri type einri
        patnr type patnr
        falnr type falnr
      returning
        value(params) type string.
    class-methods encode
      importing
        value type csequence
      returning
        value(encoded) type string.

endclass.


class ysnke_cl_medat_url implementation.


  method build_url.

    " Die Vorlage stammt aus der Funktionsgruppe ZN_MEDAT. Die dort vorhandenen Funktionsbausteine
    " können hier nicht verwendet werden, da sie SY-UNAME verwenden und direkt einen Browser aufrufen.

    try.
        check uname is not initial and patnr is not initial.

        data(connection) = read_connection( einri ).
        check connection-protokoll is not initial and connection-host_script is not initial
            and connection-username is not initial and connection-passwort is not initial.

        data(host_script) = connection-host_script.
        data(separator) = `?`.
        if host_script cs '?'.
          separator = `&`.
          data(last_position) = strlen( host_script ) - 1.
          if host_script+last_position(1) = '?' or host_script+last_position(1) = '&'.
            clear separator.
          endif.
        endif.

        data(params) = build_parameters(
            einri = einri
            patnr = patnr
            falnr = falnr
        ).
        check params is not initial.

        data(submit) = cond string( when falnr is initial then `MXML` else `RXML` ).
        data(username) = encode( connection-username ).
        data(password) = encode( connection-passwort ).
        data(user_parameter) = encode( to_upper( uname ) ).

        url = |{ to_lower( connection-protokoll ) }{ username }:{ password }@{ host_script }{ separator }|
            && |SUBMIT={ submit }&XMLR={ params }&USER={ user_parameter }|.
      catch cx_root.
        clear url.
    endtry.

  endmethod.


  method build_document_url.

    check uname is not initial and einri is not initial.

    data(template) = conv string( path ).
    data(prefix) = `<prot><usr:pwd>@<host_script>`.
    data(prefix_length) = strlen( prefix ).
    check strlen( template ) > prefix_length and template(prefix_length) eq prefix.

    data(connection) = read_connection( einri ).
    data(protocol) = to_lower( connection-protokoll ).
    check protocol eq `https://` or protocol eq `http://`.
    check connection-host_script is not initial
      and connection-username is not initial and connection-passwort is not initial.

    data(credentials) = |{ encode( connection-username ) }:{ encode( connection-passwort ) }|.
    url = template.
    replace first occurrence of '<prot>' in url with protocol.
    replace first occurrence of '<usr:pwd>' in url with credentials.
    replace first occurrence of '<host_script>' in url with connection-host_script.
    url = |{ url }&USER={ encode( uname ) }|.

  endmethod.


  method read_connection.

    select single *
      from znmedat_user
      where einri = @einri
        and art = 'DOKUMENT'
      into @connection.
    check sy-subrc = 0.

    if connection-ausfall_aktiv = abap_true.
      connection-username = connection-af_username.
      connection-passwort = connection-af_passwort.
      connection-protokoll = connection-af_protokoll.
      connection-host_script = connection-af_host_script.
    endif.

  endmethod.


  method read_fziff.

    check falnr is not initial.

    select single fziff
      from nfal
      where einri = @einri
        and falnr = @falnr
      into @fziff.

  endmethod.


  method build_parameters.

    data(normalized_falnr) = conv falnr( |{ falnr alpha = in }| ).
    data(fziff) = read_fziff(
        einri = einri
        falnr = normalized_falnr
    ).
    check falnr is initial or fziff <> space.

    params = |life+{ encode( |{ patnr alpha = out }| ) }|.
    if falnr is not initial.
      data(case_number) = normalized_falnr && fziff.
      params = |fall+{ encode( |{ case_number alpha = out }| ) }+{ params }+OPT+AFPAT|.
    endif.

    params = |{ params }+elor+998|.
    if falnr is not initial.
      params = |{ params }+count+10|.
    endif.
    params = |{ params }+eofilter+{ encode( lab_filter ) }|.

  endmethod.


  method encode.

    encoded = cl_http_utility=>escape_url( unescaped = conv string( value ) ).

  endmethod.


endclass.


