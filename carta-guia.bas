Attribute VB_Name = "CartaPropostaGuia"
Option Explicit

'==========================================================================
' Macro: PreencherCartaGuia
' Modelo: Carta Proposta - Guia (Sesc Sorocaba)
' Base de valores: DCA 21 - 00071/2026 (28/05/2026), complementar ao DCA 102/2025
'
' A macro NAO pede titulo da acao, datas nem horarios (preencha no proprio
' documento). Ela pergunta apenas modalidade, idioma do guia e a quantidade
' de refeicoes nao incluidas no roteiro, atualiza os valores e, ao final,
' ALERTA se faltar titulo, datas ou horarios de embarque/saida.
' O titulo ("[Título da Ação] - [Formato]") e o paragrafo logo acima da linha de
' embarque; a macro troca "[Formato]" por Passeio, Circuito ou Excursao.
' Remove tambem o paragrafo "Verificar orientacoes sobre valores no DCA...".
'==========================================================================

' ---- Tabela de valores do DCA 21 - 00071/2026 (R$) - valores fixos ----
Private Const CIRCUITO_PT As Double = 448
Private Const CIRCUITO_BIL As Double = 561
Private Const PASSEIO_PT As Double = 626
Private Const PASSEIO_BIL As Double = 783
Private Const EXCURSAO_PT As Double = 537
Private Const EXCURSAO_BIL As Double = 670

' Valor unitario padrao da refeicao
Private Const REFEICAO_UNITARIO As Double = 41

Private Const TITULO As String = "Carta Proposta - Guia"

' Exemplos de data/horario do modelo (se continuarem iguais, a macro alerta)
Private Const EMBARQUE_DATA_MODELO As String = "14/12/26"
Private Const EMBARQUE_HORA_MODELO As String = "8h"
Private Const RETORNO_DATA_MODELO As String = "16/12/26"
Private Const RETORNO_HORA_MODELO As String = "18h"


Public Sub PreencherCartaGuia()
    Dim doc As Document
    Set doc = ActiveDocument

    If doc.ProtectionType <> wdNoProtection Then
        MsgBox "O documento está protegido. Remova a proteção e execute a macro novamente.", vbExclamation, TITULO
        Exit Sub
    End If

    Dim modalidade As Long
    Dim bilingue As Boolean
    Dim valorDiaria As Double, nDiarias As Long
    Dim nRefeicoes As Long
    Dim s As String, r As VbMsgBoxResult

    ' 1) Modalidade --------------------------------------------------------
    If Not PedirModalidade(modalidade) Then Exit Sub

    ' 2) Idioma do guia ----------------------------------------------------
    r = MsgBox("O guia contratado é BILÍNGUE?" & vbCrLf & vbCrLf & _
               "Sim = guia bilíngue" & vbCrLf & "Não = guia em português (padrão)", _
               vbYesNoCancel + vbQuestion + vbDefaultButton2, TITULO)
    If r = vbCancel Then Exit Sub
    bilingue = (r = vbYes)

    ' 3) Residencia do guia e hospedagem ----------------------------------
    Dim residente As Boolean, hospAnterior As Boolean, hospPosterior As Boolean
    r = MsgBox("O guia RESIDE em Sorocaba?", vbYesNoCancel + vbQuestion, TITULO)
    If r = vbCancel Then Exit Sub
    residente = (r = vbYes)

    If Not residente Then
        If modalidade = 1 Then
            MsgBox "Atenção: para circuitos, o DCA recomenda contratar guia da própria cidade " & _
                   "onde o circuito será realizado (Sorocaba).", vbExclamation, TITULO
        Else
            r = MsgBox("O guia precisará se hospedar no DIA ANTERIOR ao início da atividade?" & vbCrLf & _
                       "(+1 refeição)", vbYesNoCancel + vbQuestion, TITULO)
            If r = vbCancel Then Exit Sub
            hospAnterior = (r = vbYes)

            r = MsgBox("O guia precisará se hospedar no DIA POSTERIOR (pernoite após o retorno)?" & vbCrLf & _
                       "(+1 refeição)", vbYesNoCancel + vbQuestion, TITULO)
            If r = vbCancel Then Exit Sub
            hospPosterior = (r = vbYes)
        End If
    End If

    ' 4) Diarias (valor fixo conforme DCA) ---------------------------------
    ' Hospedagem anterior/posterior NAO gera nova diaria de remuneracao:
    ' gera apenas refeicao adicional (ver passo 5).
    nDiarias = 1

    Select Case modalidade
        Case 1 ' Circuito
            valorDiaria = IIf(bilingue, CIRCUITO_BIL, CIRCUITO_PT)
        Case 2 ' Passeio de um dia
            valorDiaria = IIf(bilingue, PASSEIO_BIL, PASSEIO_PT)
        Case 3 ' Excursao
            valorDiaria = IIf(bilingue, EXCURSAO_BIL, EXCURSAO_PT)
    End Select

    ' 5) Refeicoes ---------------------------------------------------------
    ' +1 refeicao para cada hospedagem (dia anterior / posterior) e,
    ' alem disso, as refeicoes nao incluidas no roteiro.
    Dim nRefNaoIncluidas As Long
    nRefeicoes = 0
    If hospAnterior Then nRefeicoes = nRefeicoes + 1
    If hospPosterior Then nRefeicoes = nRefeicoes + 1
    If modalidade <> 1 Then   ' Circuito: sem previsao de refeicao (DCA)
        If Not PedirInteiro("Quantidade de refeições não incluída no roteiro:", nRefNaoIncluidas, 0, 0, 30) Then Exit Sub
        nRefeicoes = nRefeicoes + nRefNaoIncluidas
    End If

    ' 6) Calculos e textos -------------------------------------------------
    Dim totalDiarias As Double, totalRefeicoes As Double, totalBruto As Double
    totalDiarias = valorDiaria * nDiarias
    totalRefeicoes = REFEICAO_UNITARIO * nRefeicoes
    totalBruto = totalDiarias + totalRefeicoes

    Dim txtDiarias As String, txtRefeicao As String, txtBruto As String
    txtDiarias = "R$ " & Moeda(totalDiarias) & " (" & nDiarias & IIf(nDiarias = 1, " diária)", " diárias)")
    If nRefeicoes > 0 Then
        txtRefeicao = "R$ " & Moeda(totalRefeicoes) & " (valor unitário de R$ " & Moeda(REFEICAO_UNITARIO) & ")"
    Else
        txtRefeicao = "Não se aplica"
    End If
    txtBruto = "R$ " & Moeda(totalBruto)

    ' 7) Aplicacao no documento --------------------------------------------
    Dim falhas As String
    If Not DefinirLinha(doc, Array("Valor Total de Diárias"), "Valor Total de Diárias:", txtDiarias) Then falhas = falhas & vbCrLf & "- Valor Total de Diárias"
    If Not DefinirLinha(doc, Array("Refeição extra"), "Refeição extra:", txtRefeicao) Then falhas = falhas & vbCrLf & "- Refeição extra"
    If Not DefinirLinha(doc, Array("Valor Bruto (Pessoa Jurídica)"), "Valor Bruto (Pessoa Jurídica):", txtBruto) Then falhas = falhas & vbCrLf & "- Valor Bruto (Pessoa Jurídica)"

    ' 8) Remove o paragrafo de lembrete sobre o DCA (se existir) ----------
    Dim removeu As Boolean
    removeu = RemoverParagrafo(doc, "Verificar orientações sobre valores")

    ' 8.1) Indica a modalidade no titulo (Passeio / Circuito / Excursao) ---
    Dim titOk As Boolean
    titOk = MarcarModalidadeNoTitulo(doc, NomeModalidade(modalidade))

    ' 9) Verificacao de pendencias (titulo, datas e horarios) --------------
    Dim pend As String
    pend = VerificarPendencias(doc)

    Dim msg As String
    msg = IIf(removeu, "Parágrafo de orientação sobre o DCA removido." & vbCrLf & vbCrLf, "") & _
          "Valores atualizados:" & vbCrLf & _
          "Valor Total de Diárias: " & txtDiarias & vbCrLf & _
          "Refeição extra: " & txtRefeicao & vbCrLf & _
          "Valor Bruto (Pessoa Jurídica): " & txtBruto

    If hospAnterior Or hospPosterior Then
        msg = msg & vbCrLf & vbCrLf & "Lembrete (DCA): a hospedagem do guia deve ser reservada " & _
              "previamente pela unidade, por meio da Agência Tristar."
    End If

    If Len(falhas) > 0 Then
        msg = msg & vbCrLf & vbCrLf & "Não encontrei estes trechos no documento:" & falhas
    End If

    If Not titOk Then
        pend = pend & vbCrLf & "- A modalidade (" & NomeModalidade(modalidade) & _
               ") não foi inserida no título (verifique se o título está logo acima da linha de embarque)"
    End If

    ' Tudo certo: remove o botao do documento (se existir)
    If Len(pend) = 0 And Len(falhas) = 0 Then RemoverBotao doc

    If Len(pend) > 0 Then
        MsgBox msg & vbCrLf & vbCrLf & "ATENÇÃO - faltam informações a preencher:" & pend, vbExclamation, TITULO
    Else
        MsgBox msg & vbCrLf & vbCrLf & "Título, datas e horários conferidos.", vbInformation, TITULO
    End If
End Sub

'==========================================================================
' Verificacao de pendencias
'==========================================================================

Private Function VerificarPendencias(doc As Document) As String
    Dim txt As String, resp As String

    ' Titulo da acao: "[Título da Ação] - [Formato]" (logo acima do embarque)
    Dim pt As Paragraph, tt As String
    If Not AcharTitulo(doc, pt) Then
        resp = resp & vbCrLf & "- Título não encontrado (deve ficar logo acima da linha de embarque)"
    Else
        tt = TextoLimpo(pt)
        If Len(tt) = 0 Or InStr(tt, "[") > 0 Or InStr(tt, "]") > 0 Then
            resp = resp & vbCrLf & "- Título da ação não preenchido (ainda há texto entre colchetes)"
        End If
    End If

    ' Embarque e Saida para Retorno: precisam ter data/horario e ter sido
    ' alterados em relacao aos exemplos do modelo
    VerificarDataHora doc, Array("Data e Horário de Embarque", "Horário de Embarque"), _
                      "embarque", EMBARQUE_DATA_MODELO, EMBARQUE_HORA_MODELO, resp
    VerificarDataHora doc, Array("Data e Horário de Saída", "Horário de Saída"), _
                      "saída para retorno", RETORNO_DATA_MODELO, RETORNO_HORA_MODELO, resp

    VerificarPendencias = resp
End Function

' Confere uma linha de data/horario (ex.: "Data e Horário de Embarque: 14/12/26, 8h").
Private Sub VerificarDataHora(doc As Document, prefixos As Variant, nome As String, _
                              dataModelo As String, horaModelo As String, ByRef resp As String)
    Dim txt As String
    If Not TextoDoParagrafo(doc, prefixos, txt) Then
        resp = resp & vbCrLf & "- Linha de " & nome & " não encontrada"
        Exit Sub
    End If

    If Not TemData(txt) Then
        resp = resp & vbCrLf & "- Data de " & nome & " não preenchida"
    ElseIf InStr(1, txt, dataModelo, vbTextCompare) > 0 Then
        resp = resp & vbCrLf & "- Data de " & nome & " não foi alterada (ainda " & dataModelo & ")"
    End If

    If Not TemHora(txt) Then
        resp = resp & vbCrLf & "- Horário de " & nome & " não preenchido"
    ElseIf StrComp(HoraDaLinha(txt), horaModelo, vbTextCompare) = 0 Then
        resp = resp & vbCrLf & "- Horário de " & nome & " igual ao do modelo (" & horaModelo & "): confirme se está correto"
    End If
End Sub

' Parte da linha depois da virgula que segue a data (ex.: "8h").
Private Function HoraDaLinha(txt As String) As String
    Dim s As String, k As Long
    k = InStr(txt, ":")
    If k = 0 Then Exit Function
    s = Mid$(txt, k + 1)
    k = InStr(s, ",")
    If k = 0 Then Exit Function
    HoraDaLinha = Trim$(Mid$(s, k + 1))
End Function

Private Function TemData(txt As String) As Boolean
    TemData = (txt Like "*#/#*")
End Function

Private Function TemHora(txt As String) As Boolean
    TemHora = (txt Like "*#h*") Or (txt Like "*#:##*")
End Function

'==========================================================================
' Acesso ao documento
'==========================================================================

' Devolve o texto do primeiro paragrafo que comeca com um dos prefixos.
Private Function TextoDoParagrafo(doc As Document, prefixos As Variant, ByRef texto As String) As Boolean
    Dim p As Paragraph, i As Long, txt As String
    For Each p In doc.Paragraphs
        txt = Trim$(Replace(p.Range.Text, vbCr, ""))
        For i = LBound(prefixos) To UBound(prefixos)
            If InStr(1, txt, CStr(prefixos(i)), vbTextCompare) = 1 Then
                texto = txt
                TextoDoParagrafo = True
                Exit Function
            End If
        Next i
    Next p
End Function

' Insere no ponto do cursor um botao (campo MACROBUTTON) que aciona a macro.
' Use uma vez, no modelo (.dotm), e salve o modelo com o botao.
Public Sub InserirBotaoPreencher()
    ActiveDocument.Fields.Add Range:=Selection.Range, Type:=wdFieldEmpty, _
        Text:="MACROBUTTON PreencherCartaGuia [Clique aqui para preencher valores]", _
        PreserveFormatting:=False
End Sub

' Remove do documento o botao que aciona esta macro (e o paragrafo, se ficar vazio).
Private Sub RemoverBotao(doc As Document)
    Dim i As Long, f As Field, pr As Paragraph
    On Error Resume Next
    For i = doc.Fields.Count To 1 Step -1
        Set f = doc.Fields(i)
        If f.Type = wdFieldMacroButton Then
            If InStr(1, f.Code.Text, "PreencherCartaGuia", vbTextCompare) > 0 Then
                Set pr = f.Code.Paragraphs(1)
                f.Delete
                If Len(Trim$(Replace(pr.Range.Text, vbCr, ""))) = 0 Then pr.Range.Delete
            End If
        End If
    Next i
    On Error GoTo 0
End Sub

Private Function NomeModalidade(m As Long) As String
    Select Case m
        Case 1: NomeModalidade = "Circuito"
        Case 2: NomeModalidade = "Passeio"
        Case 3: NomeModalidade = "Excursão"
    End Select
End Function

' Preenche o formato no titulo "[Título da Ação] - [Formato]":
'  1) troca o texto "[Formato]" pela modalidade;
'  2) se "[Formato]" ja foi trocado, atualiza a modalidade no fim do titulo;
'  3) se nao houver nenhum dos dois, acrescenta " - Modalidade" ao final.
Private Function MarcarModalidadeNoTitulo(doc As Document, modalidadeTxt As String) As Boolean
    Dim p As Paragraph
    If Not AcharTitulo(doc, p) Then Exit Function

    Dim r As Range
    Set r = p.Range
    r.MoveEnd wdCharacter, -1

    ' 1) placeholder [Formato]
    With r.Find
        .ClearFormatting
        .Replacement.ClearFormatting
        .Text = "[Formato]"
        .Replacement.Text = modalidadeTxt
        .Forward = True
        .Wrap = wdFindStop
        .MatchCase = False
        .MatchWildcards = False
        If .Execute(Replace:=wdReplaceOne) Then
            MarcarModalidadeNoTitulo = True
            Exit Function
        End If
    End With

    ' 2) modalidade ja escrita no fim: atualiza
    Set r = p.Range
    r.MoveEnd wdCharacter, -1
    Dim t As String
    t = r.Text
    Do While Len(t) > 0 And Right$(t, 1) = " "
        r.MoveEnd wdCharacter, -1
        t = r.Text
    Loop
    If Len(t) = 0 Then Exit Function

    Dim m As Variant, sep As Variant, suf As String
    For Each m In Array("Circuito", "Passeio", "Excursão")
        For Each sep In Array(" " & ChrW(8211) & " ", " - ")
            suf = sep & m
            If Len(t) > Len(suf) Then
                If Right$(t, Len(suf)) = suf Then
                    doc.Range(r.End - Len(m), r.End).Text = modalidadeTxt
                    MarcarModalidadeNoTitulo = True
                    Exit Function
                End If
            End If
        Next sep
    Next m

    ' 3) acrescenta ao final
    r.InsertAfter " " & ChrW(8211) & " " & modalidadeTxt
    MarcarModalidadeNoTitulo = True
End Function

' O titulo e o paragrafo (nao vazio) imediatamente acima da linha de embarque.
Private Function AcharTitulo(doc As Document, ByRef titulo As Paragraph) As Boolean
    Dim i As Long, j As Long, txt As String
    For i = 2 To doc.Paragraphs.Count
        txt = TextoLimpo(doc.Paragraphs(i))
        If InStr(1, txt, "Data e Horário de Embarque", vbTextCompare) = 1 _
           Or InStr(1, txt, "Horário de Embarque", vbTextCompare) = 1 Then
            j = i - 1
            Do While j >= 1
                If Len(TextoLimpo(doc.Paragraphs(j))) > 0 Then Exit Do
                j = j - 1
            Loop
            If j >= 1 Then
                Set titulo = doc.Paragraphs(j)
                AcharTitulo = True
            End If
            Exit Function
        End If
    Next i
End Function

Private Function TextoLimpo(p As Paragraph) As String
    TextoLimpo = Trim$(Replace(p.Range.Text, vbCr, ""))
End Function

' Remove por inteiro (inclusive a marca de paragrafo) o primeiro paragrafo
' que comeca com o texto informado. Devolve True se removeu.
Private Function RemoverParagrafo(doc As Document, inicio As String) As Boolean
    Dim p As Paragraph, txt As String, achou As Boolean
    For Each p In doc.Paragraphs
        txt = Trim$(Replace(p.Range.Text, vbCr, ""))
        If InStr(1, txt, inicio, vbTextCompare) = 1 Then achou = True: Exit For
    Next p
    If Not achou Then Exit Function
    p.Range.Delete
    RemoverParagrafo = True
End Function

' Reescreve a linha "rotulo valor" (rotulo em negrito, valor normal).
Private Function DefinirLinha(doc As Document, prefixos As Variant, _
                              rotulo As String, valor As String) As Boolean
    Dim p As Paragraph, i As Long, txt As String, achou As Boolean
    For Each p In doc.Paragraphs
        txt = Trim$(Replace(p.Range.Text, vbCr, ""))
        For i = LBound(prefixos) To UBound(prefixos)
            If InStr(1, txt, CStr(prefixos(i)), vbTextCompare) = 1 Then achou = True: Exit For
        Next i
        If achou Then Exit For
    Next p
    If Not achou Then Exit Function

    Dim r As Range
    Set r = p.Range
    r.MoveEnd wdCharacter, -1          ' preserva a marca de parágrafo
    r.Text = rotulo & " " & valor
    r.Font.Bold = False
    doc.Range(r.Start, r.Start + Len(rotulo)).Font.Bold = True
    DefinirLinha = True
End Function

'==========================================================================
' Entradas do usuario (repetem ate ser validas; Cancelar sai da macro)
'==========================================================================

Private Function PedirModalidade(ByRef modalidade As Long) As Boolean
    Dim s As String
    Do
        s = InputBox("Modalidade da ação:" & vbCrLf & vbCrLf & _
                     "1 - Circuito (até 4 horas)" & vbCrLf & _
                     "2 - Passeio de um dia" & vbCrLf & _
                     "3 - Excursão (por diária)", TITULO, "2")
        If Len(Trim$(s)) = 0 Then Exit Function
        If s = "1" Or s = "2" Or s = "3" Then
            modalidade = CLng(s)
            PedirModalidade = True
            Exit Function
        End If
        MsgBox "Digite 1, 2 ou 3.", vbExclamation, TITULO
    Loop
End Function

Private Function PedirInteiro(prompt As String, ByRef resultado As Long, padrao As Long, _
                              minimo As Long, maximo As Long) As Boolean
    Dim s As String
    Do
        s = InputBox(prompt, TITULO, CStr(padrao))
        If Len(Trim$(s)) = 0 Then Exit Function
        If IsNumeric(s) Then
            If CDbl(s) = Int(CDbl(s)) And CDbl(s) >= minimo And CDbl(s) <= maximo Then
                resultado = CLng(s)
                PedirInteiro = True
                Exit Function
            End If
        End If
        MsgBox "Digite um número inteiro entre " & minimo & " e " & maximo & ".", vbExclamation, TITULO
    Loop
End Function

'==========================================================================
' Formatacao
'==========================================================================

Private Function Moeda(v As Double) As String
    Moeda = Format$(v, "#,##0.00")
End Function
