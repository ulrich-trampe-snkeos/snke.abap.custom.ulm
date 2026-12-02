class ysnke_cl_pmd_z_xml_xrx definition
  public
  inheriting from ysnke_cl_pmd
  create public.

  public section.

    methods get_content
        redefinition .
  protected section.
  private section.
endclass.



class ysnke_cl_pmd_z_xml_xrx implementation.


  method get_content.

    " der Content liegt als XML im Repository
    data(xml) = super->get_content( ).
    check xml is not initial.

    " im XML wird diese Transformation eingebunden:
    " <?xml-stylesheet href="http://www.klinik.uni-ulm.de/ftpdoc/klinik/sciphox/rad1/xsl/radstyle15beffrei.xsl" type="text/xsl" ?>

    " moderne Browser verweigern die Ausführung von Transformationen aus anderer Quelle, daher wird hier eine Kopie
    " der Transformation als YSNKE_RAD_BEFUND verwendet und das HTML fertig zusammengebaut

    try.
        call transformation ysnke_rad_befund
          source xml xml
          result xml r.

        check r is not initial.

        mime_type = |{ ysnke_cl_http=>contenttype_html }; charset={ ysnke_cl_http=>encoding_utf8 }|.

      catch before unwind cx_root into data(x_root).
        clear r.
        ysnke_cl_log=>handle_exception( x_root ).
    endtry.

  endmethod.


endclass.


