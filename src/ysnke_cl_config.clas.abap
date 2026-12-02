class ysnke_cl_config definition
  public
  inheriting from ysnke_cl_config_base
  create public .

  public section.

    methods prepare_gate_handler
        redefinition.

    methods route_gate_wplace_registration
        redefinition.
    methods route_gate_doctyp_registration
        redefinition.

    methods prepare_record
        redefinition.
    methods prepare_pacs_info
        redefinition.
    methods log_gate_access
        redefinition.

    methods prepare_gate_record_function
        redefinition.

  protected section.
  private section.

endclass.



class ysnke_cl_config implementation.


  method prepare_gate_handler.

    " zunächst alle Aufrufe loggen
    handler->log = abap_true.

  endmethod.


  method route_gate_wplace_registration.

    " Registrierung neuer Arbeitsmfelder steuern

    " alle Arbeitsumfelder vom Klinischen Arbeitsplatz ausblenden
    workplace-exclude = abap_true.

  endmethod.


  method route_gate_doctyp_registration.

    " Registrierung neuer Dokumenttypen steuern

    check document is bound.

    " OP-Ankerleistung soll nicht als Beschreibungstext erscheinen
    if document->sdoc-lnrls is not initial.
      select single leist from nlei into @data(leist)
        where einri = @document->sdoc-einri
        and   falnr = @document->sdoc-falnr
        and   leist = @document->sdoc-leist
        and   lnrls = @document->sdoc-lnrls.
      if leist eq 'OP-ANKER'.
        doctyp-inforgn = ysnke_if_gate_document=>info_ignore_service. " Leistung ignorieren
      endif.
    endif.

    " Word-Container Dokumente über den Word Handler anzeigen
    data(n2dt) = document->get_n2dt( ).
    if n2dt-appins eq if_ishmed_doc_constants=>co_appl_wordcontainer.
      doctyp-handlr = 'Word'.
    endif.

  endmethod.


  method prepare_record.

    " Diese Methode wird aufgerufen für
    "  - jeden Eintrag einer Sicht        (Request /view/recods)
    "  - jedes Ergebnis einer Suche       (Request /view/search)
    "  - das Ergebnis eines Barcode-Scans (Request /view/scan)

    data(treatment) = new ysnke_cl_treatment(
      uname  = handler->user_id
      einri = record-movement-einri
      patnr = record-movement-patnr
    ).

    " Behandlungsauftrag prüfen
    treatment->check_contract(
      exporting
        log_access   = abap_true
      importing
        is_temporary = data(is_temporary)
      receiving
        has_contract = data(has_contact)
    ).

    " fehlenden oder temporären Behandlungsauftrag kennzeichnen
    if has_contact ne abap_true.
      if handler->client gt 'snke.hxnow.app.2.0.0.1'.
        record-access = ysnke_if_gate_record=>access_locked.
      else.
        record-exclude = abap_true.
      endif.
    elseif is_temporary eq abap_true.
      record-access = ysnke_if_gate_record=>access_temp.
    endif.

  endmethod.


  method prepare_pacs_info.

    check document is bound.

    data(docinfo) = document->get_docinfo( ).

    " Die Aufrufparameter für den PACS Viewer stehen in DRAW-FILEP
    " <prot><host_script> patid=0001234567 accno=mray_00012345
    split docinfo-filep at 'accno=' into data(ignore) data(accno).
    check accno is not initial.

    append accno to pacsinfo-accnos.

  endmethod.


  method log_gate_access.

    " In dieser Methode kann eine kundenspezifische Protokollierung der Zugriffe eingerichtet werden.

    " Die Methode wird immer dann aufgerufen, wenn der User in der App
    "  - die Dokumente des Patienten aufruft        (Request /record/documents)
    "  - ein einzelnes Dokument zur Anzeige aufruft (Request /document/view)

    " Die Dokumentaufrufe erkennt man daran, dass DOCKEY gesetzt ist.

    data(access) = handler->access. " Zugriffslevel
    data(reason) = handler->reason. " Begründungstext des Users

    " Die Zugriffslevel SEARCH und SCAN werden nur genutzt, wenn im i.s.h.med KEIN Behandlungsauftrag
    " konfiguriert ist.

    if access eq ysnke_if_gate_record=>access_search.
      " Der Zugriff erfolgt über eine freie Patientensuche. Der Benutzer hat den Patienten
      " nach Geburtsdatum und/oder Namen gesucht und greift jetzt auf die Dokumentenliste
      " zu oder zeigt bereits ein Dokument an.
      " Die vom User eingegebene Begründung wird im Feld REASON übergeben.


    elseif access eq ysnke_if_gate_record=>access_scan.
      " Der Zugriff erfolgt über den Barcode-Scan. Der Benutzer hat den Barcode eines
      " Patienten gescannt, z.B. das Armbänchen und greift jetzt auf die Dokumentenliste
      " zu oder zeigt bereits ein Dokument an.
      " Die vom User eingegebene Begründung wird im Feld REASON übergeben.


    endif.

    " Die Zugriffslevel LOCKED und TEMP werden genutzt, wenn im i.s.h.med die Nutzung des
    " Behandlungsauftrages konfiguriert ist.

    if access eq ysnke_if_gate_record=>access_locked.
      " Der Zugriff erfolgt auf einen Patienten, zu dem es keinen regulären und auch (noch)
      " keinen temporären Behandlungsauftrag gibt.
      " Das Backend hat die Herausgabe von Daten folgerichtig verweigert.
      " Normalerweise sollte die App das aber abfangen und solche Aufrufe gar nicht machen.


    elseif access eq ysnke_if_gate_record=>access_temp.
      " Der Zugriff erfolgt auf einen Patienten, zu dem es einen temporären Behandlungsauftrag gibt.
      " Der Benutzer hat in der App zuvor die Anlage eines temporären Behandlungsauftrages bestätigt,
      " die Begründung wird im Feld REASON übergeben.


    endif.


    " Die Protokolleinträge können über die Transaktion N1ALEVAL angezeigt werden. Man kann
    " darin aber nur nach einer (bekannten) Patientennummer suchen.

    " Physisch sind die Einträge in Tabelle BALHDR gespeichert.

    " Bei asynchroner Verarbeitung wird das Dokument-Log zunächst in die Tabelle N1ASYNCEVENT gespeichert!
    " Die Verarbeitung erfolgt asynchron mit RN1_EVA_PROCESS, der regelmäßig eingeplant sein muss.

    " Tasächlich ist es eine Protokollierung im SAP Applikationslog (Tabelle BALHDR) mit
    " Objekt ISHMED und Unterobjekt ALPATIENT.

    " Die Protokollierung der Zugriffe auf Behandlungsaufträge erfolgt nicht im Audit-Log, sondern in
    " einer eigenen Tabelle N1TC_ACCESS_LOG.

    if dockey is initial.

      ysnke_cl_applog=>patient_log(
          uname  = handler->user_id
          patnr  = patnr
          einri  = einri
          tcode  = 'HXNOW'
          repid  = 'RECORD_DOCUMENTS'
      ).

    else.

      ysnke_cl_applog=>document_log(
        exporting
          uname  = handler->user_id
          dockey = dockey
          tcode  = 'HXNOW'
          repid  = 'DOCUMENT_VIEW'
      ).

    endif.

  endmethod.


  method prepare_gate_record_function.

    " nur zum Start ausführen
    check launch eq abap_true.

    if func-funcid eq 'MEDAT'.

      " URL zum MEDAT Aufruf zusammenstellen
      func-url = ysnke_cl_medat_url=>build_url(
          uname  = handler->user_id
          einri = einri
          patnr = patnr
          falnr = falnr
      ).

    endif.

  endmethod.


endclass.


