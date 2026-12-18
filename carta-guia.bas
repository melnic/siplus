
Option Explicit

' ==========================================================================
' MACRO: PreencherCartaGuia
' MODELO: Carta Proposta - Guia (Sesc Sorocaba)
' TABELA: Remuneração 2027
'
' A macro pergunta modalidade, idioma, quantidade de diárias (excursão),
' hospedagem e refeições complementares.
'
' NÃO altera o título, as datas ou os horários.
' Apenas verifica se esses campos estão preenchidos.
'
' Atualiza:
'   Valor Total de Diárias
'   Refeição extra
'   Valor Bruto (Pessoa Jurídica)
' ==========================================================================

' ---- Tabela de remuneração 2027 (R$) ----

Private Const CIRCUITO_PT As Double = 464
Private Const CIRCUITO_BIL As Double = 580

Private Const PASSEIO_PT As Double = 648
Private Const PASSEIO_BIL As Double = 810

Private Const EXCURSAO_PT As Double = 556
Private Const EXCURSAO_BIL As Double = 693

' Valor unitário padrão da refeição complementar
Private Const REFEICAO_UNITARIO As Double = 43.5

Private Const TITULO_MACRO As String = "Carta Proposta - Guia"

' ==========================================================================
' PROCEDIMENTO PRINCIPAL
' ==========================================================================

Public Sub PreencherCartaGuia()

    Dim doc As Document
    Set doc = ActiveDocument

    If doc.ProtectionType <> wdNoProtection Then
        MsgBox "O documento está protegido. Remova a proteção e execute " & _
               "a macro novamente.", vbExclamation, TITULO_MACRO
        Exit Sub
    End If

    Dim modalidade As Long
    Dim bilingue As Boolean
    Dim valorDiaria As Double
    Dim nDiarias As Long
    Dim nRefeicoes As Long
    Dim nRefNaoIncluidas As Long

    Dim residente As Boolean
    Dim hospAnterior As Boolean
    Dim hospPosterior As Boolean

    Dim r As VbMsgBoxResult

    ' ----------------------------------------------------------------------
    ' 1. Modalidade
    ' ----------------------------------------------------------------------

    If Not PedirModalidade(modalidade) Then Exit Sub

    ' ----------------------------------------------------------------------
    ' 2. Idioma do guia
    ' ----------------------------------------------------------------------

    r = MsgBox( _
        "O guia contratado é BILÍNGUE?" & vbCrLf & vbCrLf & _
        "Sim = guia bilíngue" & vbCrLf & _
        "Não = guia em português", _
        vbYesNoCancel + vbQuestion + vbDefaultButton2, TITULO_MACRO)

    If r = vbCancel Then Exit Sub

    bilingue = (r = vbYes)

    ' ----------------------------------------------------------------------
    ' 3. Residência do guia e hospedagem
    ' ----------------------------------------------------------------------

    r = MsgBox( _
        "O guia RESIDE em Sorocaba?", _
        vbYesNoCancel + vbQuestion, TITULO_MACRO)

    If r = vbCancel Then Exit Sub

    residente = (r = vbYes)

    If Not residente Then

        If modalidade = 1 Then

            MsgBox _
                "Atenção: para circuitos, recomenda-se contratar guia " & _
                "da própria cidade onde a atividade será realizada.", _
                vbExclamation, TITULO_MACRO

        Else

            r = MsgBox( _
                "O guia precisará se hospedar no DIA ANTERIOR ao início " & _
                "da atividade?" & vbCrLf & vbCrLf & _
                "Sim = acrescentar uma refeição.", _
                vbYesNoCancel + vbQuestion, TITULO_MACRO)

            If r = vbCancel Then Exit Sub

            hospAnterior = (r = vbYes)

            r = MsgBox( _
                "O guia precisará se hospedar no DIA POSTERIOR, " & _
                "após o retorno?" & vbCrLf & vbCrLf & _
                "Sim = acrescentar uma refeição.", _
                vbYesNoCancel + vbQuestion, TITULO_MACRO)

            If r = vbCancel Then Exit Sub

            hospPosterior = (r = vbYes)

        End If

    End If

    ' ----------------------------------------------------------------------
    ' 4. Quantidade de diárias
    ' ----------------------------------------------------------------------

    nDiarias = 1

    If modalidade = 3 Then

        If Not PedirInteiro( _
            "Quantidade de diárias da viagem nacional:", _
            nDiarias, 1, 1, 30) Then Exit Sub

    End If

    ' ----------------------------------------------------------------------
    ' 5. Valor da diária conforme modalidade e idioma
    ' ----------------------------------------------------------------------

    Select Case modalidade

        Case 1 ' Circuito

            valorDiaria = IIf( _
                bilingue, CIRCUITO_BIL, CIRCUITO_PT)

        Case 2 ' Passeio de um dia

            valorDiaria = IIf( _
                bilingue, PASSEIO_BIL, PASSEIO_PT)

        Case 3 ' Viagem nacional / excursão

            valorDiaria = IIf( _
                bilingue, EXCURSAO_BIL, EXCURSAO_PT)

    End Select

    ' ----------------------------------------------------------------------
    ' 6. Refeições
    ' ----------------------------------------------------------------------

    nRefeicoes = 0

    If hospAnterior Then
        nRefeicoes = nRefeicoes + 1
    End If

    If hospPosterior Then
        nRefeicoes = nRefeicoes + 1
    End If

    ' Circuitos não recebem cálculo de refeição complementar.
    If modalidade <> 1 Then

        If Not PedirInteiro( _
            "Quantas refeições adicionais não estão incluídas no roteiro?", _
            nRefNaoIncluidas, 0, 0, 30) Then Exit Sub

        nRefeicoes = nRefeicoes + nRefNaoIncluidas

    End If

    ' ----------------------------------------------------------------------
    ' 7. Cálculos
    ' ----------------------------------------------------------------------

    Dim totalDiarias As Double
    Dim totalRefeicoes As Double
    Dim totalBruto As Double

    totalDiarias = valorDiaria * nDiarias

    totalRefeicoes = REFEICAO_UNITARIO * nRefeicoes

    totalBruto = totalDiarias + totalRefeicoes

    ' ----------------------------------------------------------------------
    ' 8. Textos para o documento
    ' ----------------------------------------------------------------------

    Dim txtDiarias As String
    Dim txtRefeicao As String
    Dim txtBruto As String

    txtDiarias = "R$ " & Moeda(totalDiarias) & _
        " (" & nDiarias & IIf(nDiarias = 1, " diária)", " diárias)")

    If nRefeicoes > 0 Then

        txtRefeicao = "R$ " & Moeda(totalRefeicoes) & _
            " (valor unitário de R$ " & _
            Moeda(REFEICAO_UNITARIO) & ")"

    Else

        txtRefeicao = "Não se aplica"

    End If

    txtBruto = "R$ " & Moeda(totalBruto)

    ' ----------------------------------------------------------------------
    ' 9. Conferência antes de alterar o documento
    ' ----------------------------------------------------------------------

    Dim resumo As String

    resumo = "Confira os dados antes de atualizar a carta:" & _
        vbCrLf & vbCrLf & _
        "Modalidade: " & NomeModalidade(modalidade) & vbCrLf & _
        "Idioma: " & IIf(bilingue, "Bilíngue", "Português") & vbCrLf & _
        "Quantidade de diárias: " & nDiarias & vbCrLf & _
        "Valor por diária: R$ " & Moeda(valorDiaria) & vbCrLf & _
        "Hospedagem anterior: " & SimNao(hospAnterior) & vbCrLf & _
        "Pernoite posterior: " & SimNao(hospPosterior) & vbCrLf & _
        vbCrLf & _
        "Valor Total de Diárias: " & txtDiarias & vbCrLf & _
        "Refeição extra: " & txtRefeicao & vbCrLf & _
        "Valor Bruto (Pessoa Jurídica): " & txtBruto

    If modalidade = 1 Then

        resumo = resumo & vbCrLf & vbCrLf & _
            "ATENÇÃO: circuito limitado a 4 horas."

    ElseIf modalidade = 2 Then

        resumo = resumo & vbCrLf & vbCrLf & _
            "ATENÇÃO: passeio de um dia limitado a 8 horas."

    End If

    r = MsgBox( _
        resumo & vbCrLf & vbCrLf & _
        "Deseja aplicar esses valores ao documento?", _
        vbYesNoCancel + vbQuestion + vbDefaultButton2, TITULO_MACRO)

    If r <> vbYes Then Exit Sub

    ' ----------------------------------------------------------------------
    ' 10. Atualização dos três campos financeiros
    ' ----------------------------------------------------------------------

    Dim falhas As String

    If Not DefinirLinha(doc, _
        Array("Valor Total de Diárias"), _
        "Valor Total de Diárias:", txtDiarias) Then

        falhas = falhas & vbCrLf & "- Valor Total de Diárias"

    End If

    If Not DefinirLinha(doc, _
        Array("Refeição extra"), _
        "Refeição extra:", txtRefeicao) Then

        falhas = falhas & vbCrLf & "- Refeição extra"

    End If

    If Not DefinirLinha(doc, _
        Array("Valor Bruto (Pessoa Jurídica)"), _
        "Valor Bruto (Pessoa Jurídica):", txtBruto) Then

        falhas = falhas & vbCrLf & "- Valor Bruto (Pessoa Jurídica)"

    End If

    ' ----------------------------------------------------------------------
    ' 11. Remoção do lembrete sobre o DCA, se existir
    ' ----------------------------------------------------------------------

    Dim removeu As Boolean

    removeu = RemoverParagrafo( _
        doc, "Verificar orientações sobre valores")

    ' ----------------------------------------------------------------------
    ' 12. Verificação de título, datas e horários
    ' ----------------------------------------------------------------------

    Dim pend As String

    pend = VerificarPendencias(doc)

    ' ----------------------------------------------------------------------
    ' 13. Mensagem final
    ' ----------------------------------------------------------------------

    Dim msg As String

    msg = "Valores atualizados:" & vbCrLf & _
        "Valor Total de Diárias: " & txtDiarias & vbCrLf & _
        "Refeição extra: " & txtRefeicao & vbCrLf & _
        "Valor Bruto (Pessoa Jurídica): " & txtBruto

    If removeu Then

        msg = msg & vbCrLf & vbCrLf & _
            "Parágrafo de orientação sobre o DCA removido."

    End If

    If hospAnterior Or hospPosterior Then

        msg = msg & vbCrLf & vbCrLf & _
            "Lembrete: a hospedagem do guia deve ser reservada " & _
            "previamente pela unidade, por meio da Agência Tristar."

    End If

    If Len(falhas) > 0 Then

        msg = msg & vbCrLf & vbCrLf & _
            "Não encontrei estes campos no documento:" & falhas

    End If

    If Len(pend) > 0 Then

        MsgBox msg & vbCrLf & vbCrLf & _
            "ATENÇÃO - verifique estas informações:" & pend, _
            vbExclamation, TITULO_MACRO

    ElseIf Len(falhas) > 0 Then

        MsgBox msg, vbExclamation, TITULO_MACRO

    Else

        MsgBox msg & vbCrLf & vbCrLf & _
            "Título, datas e horários conferidos.", _
            vbInformation, TITULO_MACRO

    End If

End Sub

' ==========================================================================
' VERIFICAÇÃO DE PENDÊNCIAS
' ==========================================================================

Private Function VerificarPendencias(doc As Document) As String

    Dim resp As String
    Dim p As Paragraph
    Dim tituloAcao As String

    ' Título: parágrafo não vazio imediatamente acima do embarque.
    If Not AcharTitulo(doc, p) Then

        resp = resp & vbCrLf & _
            "- Título da ação não encontrado."

    Else

        tituloAcao = TextoLimpo(p)

        If Len(tituloAcao) = 0 Or _
           InStr(tituloAcao, "[") > 0 Or _
           InStr(tituloAcao, "]") > 0 Then

            resp = resp & vbCrLf & _
                "- Título da ação não preenchido."

        End If

    End If

    ' Embarque.
    VerificarDataHora doc, _
        Array("Data e Horário de Embarque"), _
        "embarque", resp

    ' Saída para retorno.
    VerificarDataHora doc, _
        Array("Data e Horário de Saída para Retorno", _
              "Data e Horário de Saída"), _
        "saída para retorno", resp

    VerificarPendencias = resp

End Function

' --------------------------------------------------------------------------
' Confere se a linha de data e horário existe e possui conteúdo.
' --------------------------------------------------------------------------

Private Sub VerificarDataHora( _
    doc As Document, _
    prefixos As Variant, _
    nome As String, _
    ByRef resp As String)

    Dim txt As String

    If Not TextoDoParagrafo(doc, prefixos, txt) Then

        resp = resp & vbCrLf & _
            "- Linha de " & nome & " não encontrada."

        Exit Sub

    End If

    Dim k As Long
    k = InStr(txt, ":")

    If k = 0 Then

        resp = resp & vbCrLf & _
            "- Linha de " & nome & " sem preenchimento."

        Exit Sub

    End If

    If Len(Trim$(Mid$(txt, k + 1))) = 0 Then

        resp = resp & vbCrLf & _
            "- Data e horário de " & nome & " não preenchidos."

    End If

End Sub

' ==========================================================================
' ACESSO AO DOCUMENTO
' ==========================================================================

' Devolve o texto do primeiro parágrafo que começa com um dos prefixos.

Private Function TextoDoParagrafo( _
    doc As Document, _
    prefixos As Variant, _
    ByRef texto As String) As Boolean

    Dim p As Paragraph
    Dim i As Long
    Dim txt As String

    For Each p In doc.Paragraphs

        txt = TextoLimpo(p)

        For i = LBound(prefixos) To UBound(prefixos)

            If InStr(1, txt, CStr(prefixos(i)), vbTextCompare) = 1 Then

                texto = txt
                TextoDoParagrafo = True
                Exit Function

            End If

        Next i

    Next p

End Function

' Retorna o título como o parágrafo não vazio imediatamente anterior
' à linha de embarque. Não altera o conteúdo do título.

Private Function AcharTitulo( _
    doc As Document, _
    ByRef tituloAcao As Paragraph) As Boolean

    Dim i As Long
    Dim j As Long
    Dim txt As String

    For i = 2 To doc.Paragraphs.Count

        txt = TextoLimpo(doc.Paragraphs(i))

        If InStr(1, txt, _
            "Data e Horário de Embarque", vbTextCompare) = 1 Then

            j = i - 1

            Do While j >= 1

                If Len(TextoLimpo(doc.Paragraphs(j))) > 0 Then
                    Exit Do
                End If

                j = j - 1

            Loop

            If j >= 1 Then

                Set tituloAcao = doc.Paragraphs(j)
                AcharTitulo = True

            End If

            Exit Function

        End If

    Next i

End Function

Private Function TextoLimpo(p As Paragraph) As String

    TextoLimpo = Trim$(Replace(p.Range.Text, vbCr, ""))

End Function

' ==========================================================================
' ATUALIZAÇÃO DOS CAMPOS FINANCEIROS
' ==========================================================================

' Atualiza o texto após o rótulo, preservando a marca de parágrafo
' e mantendo o rótulo em negrito.

Private Function DefinirLinha( _
    doc As Document, _
    prefixos As Variant, _
    rotulo As String, _
    valor As String) As Boolean

    Dim p As Paragraph
    Dim i As Long
    Dim txt As String
    Dim achou As Boolean

    For Each p In doc.Paragraphs

        txt = TextoLimpo(p)

        For i = LBound(prefixos) To UBound(prefixos)

            If InStr(1, txt, CStr(prefixos(i)), vbTextCompare) = 1 Then

                achou = True
                Exit For

            End If

        Next i

        If achou Then Exit For

    Next p

    If Not achou Then Exit Function

    Dim r As Range

    Set r = p.Range

    ' Preserva a marca de parágrafo.
    r.MoveEnd wdCharacter, -1

    ' Atualiza o conteúdo da linha.
    r.Text = rotulo & " " & valor

    ' Formata o rótulo em negrito.
    r.Font.Bold = False

    doc.Range( _
        r.Start, _
        r.Start + Len(rotulo)).Font.Bold = True

    DefinirLinha = True

End Function

' ==========================================================================
' REMOÇÃO DE PARÁGRAFO
' ==========================================================================

Private Function RemoverParagrafo( _
    doc As Document, _
    inicio As String) As Boolean

    Dim p As Paragraph
    Dim txt As String
    Dim achou As Boolean

    For Each p In doc.Paragraphs

        txt = TextoLimpo(p)

        If InStr(1, txt, inicio, vbTextCompare) = 1 Then

            achou = True
            Exit For

        End If

    Next p

    If Not achou Then Exit Function

    p.Range.Delete

    RemoverParagrafo = True

End Function

' ==========================================================================
' ENTRADAS DO USUÁRIO
' ==========================================================================

Private Function PedirModalidade( _
    ByRef modalidade As Long) As Boolean

    Dim s As String

    Do

        s = InputBox( _
            "Modalidade da ação:" & vbCrLf & vbCrLf & _
            "1 - Circuito (até 4 horas)" & vbCrLf & _
            "2 - Passeio de um dia (até 8 horas)" & vbCrLf & _
            "3 - Viagem nacional / Excursão (por diária)", _
            TITULO_MACRO, "2")

        If Len(Trim$(s)) = 0 Then Exit Function

        If s = "1" Or s = "2" Or s = "3" Then

            modalidade = CLng(s)
            PedirModalidade = True
            Exit Function

        End If

        MsgBox "Digite 1, 2 ou 3.", vbExclamation, TITULO_MACRO

    Loop

End Function

Private Function PedirInteiro( _
    prompt As String, _
    ByRef resultado As Long, _
    padrao As Long, _
    minimo As Long, _
    maximo As Long) As Boolean

    Dim s As String

    Do

        s = InputBox( _
            prompt, TITULO_MACRO, CStr(padrao))

        If Len(Trim$(s)) = 0 Then Exit Function

        If IsNumeric(s) Then

            If CDbl(s) = Int(CDbl(s)) And _
               CDbl(s) >= minimo And _
               CDbl(s) <= maximo Then

                resultado = CLng(s)
                PedirInteiro = True
                Exit Function

            End If

        End If

        MsgBox _
            "Digite um número inteiro entre " & _
            minimo & " e " & maximo & ".", _
            vbExclamation, TITULO_MACRO

    Loop

End Function

' ==========================================================================
' FUNÇÕES AUXILIARES
' ==========================================================================

Private Function NomeModalidade(m As Long) As String

    Select Case m

        Case 1
            NomeModalidade = "Circuito"

        Case 2
            NomeModalidade = "Passeio de um dia"

        Case 3
            NomeModalidade = "Viagem nacional / Excursão"

    End Select

End Function

Private Function SimNao(valor As Boolean) As String

    If valor Then
        SimNao = "Sim"
    Else
        SimNao = "Não"
    End If

End Function

Private Function Moeda(v As Double) As String

    Moeda = Format$(v, "#,##0.00")

End Function


