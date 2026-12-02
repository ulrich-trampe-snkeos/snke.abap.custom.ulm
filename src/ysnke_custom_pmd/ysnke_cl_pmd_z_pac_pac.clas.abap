class ysnke_cl_pmd_z_pac_pac definition
  public
  inheriting from ysnke_cl_pmd
  create public.

  public section.
    methods collect_view_content
        redefinition.

  protected section.
  private section.
endclass.



class ysnke_cl_pmd_z_pac_pac implementation.


  method collect_view_content.

    " setze die Dokumentinfo als Überschrift
    data(info) = get_description( ).
    if info is not initial.
      pmddata->set_title( conv #( info ) ).
    endif.

    " ansonsten nur einen Hinweis einblenden
    pmddata->add_paragraph(
        alias  = '#INFO'
        value  = 'Die Bilder können Sie über den grünen Button oben rechts aufrufen.'
        parent = pmddata->add_section( alias = '#SECTION' )
    ).

  endmethod.


endclass.


