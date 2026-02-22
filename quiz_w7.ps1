#requires -version 2.0
Set-StrictMode -Off

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:BaseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:RightCount = 0
$script:WrongCount = 0
$script:CurrentQuestionIndex = 0
$script:Questions = @()
$script:CurrentMusic = $null
$script:ActiveGifTimers = @()

function Join-AssetPath([string]$name) {
    if ([string]::IsNullOrEmpty($name)) { return $null }
    return [System.IO.Path]::Combine($script:BaseDir, $name)
}

function Set-BackgroundIfExists($control, [string]$fileName) {
    $p = Join-AssetPath $fileName
    if ($p -and [System.IO.File]::Exists($p)) {
        try {
            $img = [System.Drawing.Image]::FromFile($p)
            $control.BackgroundImage = $img
            $control.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::Stretch
        } catch {}
    }
}

function Stop-AllGifTimers {
    foreach ($t in $script:ActiveGifTimers) {
        try { $t.Stop(); $t.Dispose() } catch {}
    }
    $script:ActiveGifTimers = @()
}

function Add-FloatingGifs($panel, [string]$gif1, [string]$gif2) {
    $items = @($gif1, $gif2)
    $startY = 30

    foreach ($name in $items) {
        $path = Join-AssetPath $name
        if (-not ([System.IO.File]::Exists($path))) { continue }

        $pb = New-Object System.Windows.Forms.PictureBox
        $pb.BackColor = [System.Drawing.Color]::Transparent
        $pb.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
        $pb.Size = New-Object System.Drawing.Size(120, 120)
        $pb.Location = New-Object System.Drawing.Point((Get-Random -Minimum 10 -Maximum 500), $startY)
        $startY += 140
        try {
            $pb.Image = [System.Drawing.Image]::FromFile($path)
        } catch {
            continue
        }

        $panel.Controls.Add($pb)
        $pb.SendToBack()

        $vx = Get-Random -Minimum 1 -Maximum 3
        $vy = Get-Random -Minimum 1 -Maximum 3
        if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $vx = -$vx }
        if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $vy = -$vy }

        $timer = New-Object System.Windows.Forms.Timer
        $timer.Interval = 40
        $timer.Add_Tick({
            if ($pb.IsDisposed -or $panel.IsDisposed) { return }
            $nx = $pb.Left + $vx
            $ny = $pb.Top + $vy

            if ($nx -lt 0 -or ($nx + $pb.Width) -gt $panel.Width) {
                $vx = -$vx
                $nx = $pb.Left + $vx
            }
            if ($ny -lt 0 -or ($ny + $pb.Height) -gt $panel.Height) {
                $vy = -$vy
                $ny = $pb.Top + $vy
            }
            $pb.Left = $nx
            $pb.Top = $ny
        })
        $timer.Start()
        $script:ActiveGifTimers += $timer
    }
}

function Start-StageMusic([string]$fileName) {
    if ($script:CurrentMusic) {
        try { $script:CurrentMusic.Stop() } catch {}
        $script:CurrentMusic = $null
    }

    $p = Join-AssetPath $fileName
    if (-not ($p -and [System.IO.File]::Exists($p))) { return }

    try {
        $player = New-Object System.Media.SoundPlayer $p
        $player.PlayLooping()
        $script:CurrentMusic = $player
    } catch {}
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Конструктор викторины'
$form.StartPosition = 'CenterScreen'
$form.Size = New-Object System.Drawing.Size(900, 640)
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false

$panelEditor = New-Object System.Windows.Forms.Panel
$panelEditor.Dock = 'Fill'

$panelStart = New-Object System.Windows.Forms.Panel
$panelStart.Dock = 'Fill'
$panelStart.Visible = $false

$panelQuiz = New-Object System.Windows.Forms.Panel
$panelQuiz.Dock = 'Fill'
$panelQuiz.Visible = $false

$panelEnd = New-Object System.Windows.Forms.Panel
$panelEnd.Dock = 'Fill'
$panelEnd.Visible = $false

$form.Controls.AddRange(@($panelEditor, $panelStart, $panelQuiz, $panelEnd))

# --- Editor panel ---
$lblMain = New-Object System.Windows.Forms.Label
$lblMain.Text = 'Создание викторины'
$lblMain.Font = New-Object System.Drawing.Font('Segoe UI',18,[System.Drawing.FontStyle]::Bold)
$lblMain.AutoSize = $true
$lblMain.Location = New-Object System.Drawing.Point(20,15)

$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = 'Название викторины:'
$lblTitle.AutoSize = $true
$lblTitle.Location = New-Object System.Drawing.Point(24,70)

$tbTitle = New-Object System.Windows.Forms.TextBox
$tbTitle.Location = New-Object System.Drawing.Point(24,92)
$tbTitle.Width = 430

$lblQuestion = New-Object System.Windows.Forms.Label
$lblQuestion.Text = 'Вопрос:'
$lblQuestion.AutoSize = $true
$lblQuestion.Location = New-Object System.Drawing.Point(24,130)

$tbQuestion = New-Object System.Windows.Forms.TextBox
$tbQuestion.Location = New-Object System.Drawing.Point(24,152)
$tbQuestion.Size = New-Object System.Drawing.Size(520, 55)
$tbQuestion.Multiline = $true

$answerBoxes = @()
for ($i=0; $i -lt 4; $i++) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = ('Ответ {0}:' -f ($i+1))
    $l.AutoSize = $true
    $l.Location = New-Object System.Drawing.Point(24, 220 + ($i*52))

    $t = New-Object System.Windows.Forms.TextBox
    $t.Location = New-Object System.Drawing.Point(90, 217 + ($i*52))
    $t.Width = 454

    $panelEditor.Controls.Add($l)
    $panelEditor.Controls.Add($t)
    $answerBoxes += $t
}

$lblCorrect = New-Object System.Windows.Forms.Label
$lblCorrect.Text = 'Правильный ответ (1-4):'
$lblCorrect.AutoSize = $true
$lblCorrect.Location = New-Object System.Drawing.Point(24,430)

$numCorrect = New-Object System.Windows.Forms.NumericUpDown
$numCorrect.Location = New-Object System.Drawing.Point(205, 427)
$numCorrect.Minimum = 1
$numCorrect.Maximum = 4
$numCorrect.Value = 1

$btnAddQuestion = New-Object System.Windows.Forms.Button
$btnAddQuestion.Text = 'Добавить вопрос'
$btnAddQuestion.Size = New-Object System.Drawing.Size(160,35)
$btnAddQuestion.Location = New-Object System.Drawing.Point(24,475)

$btnDone = New-Object System.Windows.Forms.Button
$btnDone.Text = 'Готово'
$btnDone.Size = New-Object System.Drawing.Size(120,35)
$btnDone.Location = New-Object System.Drawing.Point(200,475)

$lbQuestions = New-Object System.Windows.Forms.ListBox
$lbQuestions.Location = New-Object System.Drawing.Point(580,92)
$lbQuestions.Size = New-Object System.Drawing.Size(280,350)

$lblCount = New-Object System.Windows.Forms.Label
$lblCount.Text = 'Вопросов: 0'
$lblCount.AutoSize = $true
$lblCount.Location = New-Object System.Drawing.Point(580,455)

$panelEditor.Controls.AddRange(@($lblMain,$lblTitle,$tbTitle,$lblQuestion,$tbQuestion,$lblCorrect,$numCorrect,$btnAddQuestion,$btnDone,$lbQuestions,$lblCount))

# --- Start panel ---
$lblStartTitle = New-Object System.Windows.Forms.Label
$lblStartTitle.Font = New-Object System.Drawing.Font('Segoe UI',24,[System.Drawing.FontStyle]::Bold)
$lblStartTitle.AutoSize = $true
$lblStartTitle.Location = New-Object System.Drawing.Point(30,180)

$btnStartQuiz = New-Object System.Windows.Forms.Button
$btnStartQuiz.Text = 'Начать'
$btnStartQuiz.Size = New-Object System.Drawing.Size(200,60)
$btnStartQuiz.Location = New-Object System.Drawing.Point(30,270)
$btnStartQuiz.Font = New-Object System.Drawing.Font('Segoe UI',16,[System.Drawing.FontStyle]::Bold)

$panelStart.Controls.AddRange(@($lblStartTitle,$btnStartQuiz))

# --- Quiz panel ---
$lblQuizQuestion = New-Object System.Windows.Forms.Label
$lblQuizQuestion.Font = New-Object System.Drawing.Font('Segoe UI',16,[System.Drawing.FontStyle]::Bold)
$lblQuizQuestion.Size = New-Object System.Drawing.Size(840,90)
$lblQuizQuestion.Location = New-Object System.Drawing.Point(25,20)

$quizButtons = @()
for ($i=0; $i -lt 4; $i++) {
    $rb = New-Object System.Windows.Forms.RadioButton
    $rb.Appearance = 'Button'
    $rb.TextAlign = 'MiddleCenter'
    $rb.Font = New-Object System.Drawing.Font('Segoe UI',12,[System.Drawing.FontStyle]::Regular)
    $rb.Size = New-Object System.Drawing.Size(390,70)
    $rb.Location = New-Object System.Drawing.Point(25 + (($i % 2) * 415), 130 + ([int]($i/2) * 95))
    $rb.Tag = $i
    $rb.BackColor = [System.Drawing.Color]::White
    $quizButtons += $rb
    $panelQuiz.Controls.Add($rb)
}

$lblResult = New-Object System.Windows.Forms.Label
$lblResult.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold)
$lblResult.AutoSize = $true
$lblResult.Location = New-Object System.Drawing.Point(25,335)

$lblProgress = New-Object System.Windows.Forms.Label
$lblProgress.AutoSize = $true
$lblProgress.Font = New-Object System.Drawing.Font('Segoe UI',11,[System.Drawing.FontStyle]::Regular)
$lblProgress.Location = New-Object System.Drawing.Point(25,370)

$btnNext = New-Object System.Windows.Forms.Button
$btnNext.Text = 'Далее'
$btnNext.Size = New-Object System.Drawing.Size(130,40)
$btnNext.Location = New-Object System.Drawing.Point(25,420)
$btnNext.Visible = $false

$panelQuiz.Controls.AddRange(@($lblQuizQuestion,$lblResult,$lblProgress,$btnNext))

# --- End panel ---
$lblEnd = New-Object System.Windows.Forms.Label
$lblEnd.Text = 'Окончание викторины'
$lblEnd.Font = New-Object System.Drawing.Font('Segoe UI',24,[System.Drawing.FontStyle]::Bold)
$lblEnd.AutoSize = $true
$lblEnd.Location = New-Object System.Drawing.Point(30,160)

$lblStats = New-Object System.Windows.Forms.Label
$lblStats.Font = New-Object System.Drawing.Font('Segoe UI',16,[System.Drawing.FontStyle]::Regular)
$lblStats.AutoSize = $true
$lblStats.Location = New-Object System.Drawing.Point(35,250)

$btnClose = New-Object System.Windows.Forms.Button
$btnClose.Text = 'Закрыть'
$btnClose.Size = New-Object System.Drawing.Size(160,45)
$btnClose.Location = New-Object System.Drawing.Point(35,330)
$btnClose.Add_Click({ $form.Close() })

$panelEnd.Controls.AddRange(@($lblEnd,$lblStats,$btnClose))

function Show-Stage([string]$stageName) {
    $panelEditor.Visible = $false
    $panelStart.Visible = $false
    $panelQuiz.Visible = $false
    $panelEnd.Visible = $false

    Stop-AllGifTimers

    switch ($stageName) {
        'editor' {
            $panelEditor.Visible = $true
            Set-BackgroundIfExists $panelEditor 'bg_editor.jpg'
            Add-FloatingGifs $panelEditor 'float1_editor.gif' 'float2_editor.gif'
            Start-StageMusic 'music_editor.wav'
        }
        'start' {
            $panelStart.Visible = $true
            Set-BackgroundIfExists $panelStart 'bg_start.jpg'
            Add-FloatingGifs $panelStart 'float1_start.gif' 'float2_start.gif'
            Start-StageMusic 'music_start.wav'
        }
        'quiz' {
            $panelQuiz.Visible = $true
            Set-BackgroundIfExists $panelQuiz 'bg_quiz.jpg'
            Add-FloatingGifs $panelQuiz 'float1_quiz.gif' 'float2_quiz.gif'
            Start-StageMusic 'music_quiz.wav'
        }
        'end' {
            $panelEnd.Visible = $true
            Set-BackgroundIfExists $panelEnd 'bg_end.jpg'
            Add-FloatingGifs $panelEnd 'float1_end.gif' 'float2_end.gif'
            Start-StageMusic 'music_end.wav'
        }
    }
}

function Reset-ButtonColors {
    foreach ($rb in $quizButtons) { $rb.BackColor = [System.Drawing.Color]::White }
}

function Load-Question([int]$index) {
    if ($index -ge $script:Questions.Count) {
        $lblStats.Text = "Верных выборов: $($script:RightCount)`nНеверных выборов: $($script:WrongCount)"
        Show-Stage 'end'
        return
    }

    $q = $script:Questions[$index]
    $lblQuizQuestion.Text = $q.Question
    for ($i=0; $i -lt 4; $i++) {
        $quizButtons[$i].Checked = $false
        $quizButtons[$i].Text = $q.Answers[$i]
    }
    Reset-ButtonColors
    $lblResult.Text = ''
    $btnNext.Visible = $false
    $lblProgress.Text = ('Вопрос {0} из {1}' -f ($index+1), $script:Questions.Count)
}

$btnAddQuestion.Add_Click({
    if ([string]::IsNullOrWhiteSpace($tbQuestion.Text)) {
        [System.Windows.Forms.MessageBox]::Show('Введите текст вопроса.','Ошибка','OK','Warning') | Out-Null
        return
    }

    $answers = @()
    foreach ($tb in $answerBoxes) {
        if ([string]::IsNullOrWhiteSpace($tb.Text)) {
            [System.Windows.Forms.MessageBox]::Show('Заполните все 4 варианта ответа.','Ошибка','OK','Warning') | Out-Null
            return
        }
        $answers += $tb.Text
    }

    $obj = New-Object PSObject
    Add-Member -InputObject $obj -MemberType NoteProperty -Name Question -Value $tbQuestion.Text
    Add-Member -InputObject $obj -MemberType NoteProperty -Name Answers -Value $answers
    Add-Member -InputObject $obj -MemberType NoteProperty -Name CorrectIndex -Value ([int]$numCorrect.Value - 1)

    $script:Questions += $obj
    $lbQuestions.Items.Add(('В{0}: {1}' -f $script:Questions.Count, $tbQuestion.Text)) | Out-Null
    $lblCount.Text = 'Вопросов: ' + $script:Questions.Count

    $tbQuestion.Clear()
    foreach ($tb in $answerBoxes) { $tb.Clear() }
    $numCorrect.Value = 1
})

$btnDone.Add_Click({
    if ([string]::IsNullOrWhiteSpace($tbTitle.Text)) {
        [System.Windows.Forms.MessageBox]::Show('Введите название викторины.','Ошибка','OK','Warning') | Out-Null
        return
    }
    if ($script:Questions.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show('Добавьте хотя бы один вопрос.','Ошибка','OK','Warning') | Out-Null
        return
    }

    $lblStartTitle.Text = $tbTitle.Text
    Show-Stage 'start'
})

$btnStartQuiz.Add_Click({
    $script:CurrentQuestionIndex = 0
    $script:RightCount = 0
    $script:WrongCount = 0
    Show-Stage 'quiz'
    Load-Question $script:CurrentQuestionIndex
})

foreach ($rb in $quizButtons) {
    $rb.Add_CheckedChanged({
        if (-not $this.Checked) { return }

        $q = $script:Questions[$script:CurrentQuestionIndex]
        $selectedIndex = [int]$this.Tag
        $btnNext.Visible = $true

        if ($selectedIndex -eq $q.CorrectIndex) {
            $script:RightCount++
            $lblResult.ForeColor = [System.Drawing.Color]::Green
            $lblResult.Text = 'Верно'
        } else {
            $script:WrongCount++
            $lblResult.ForeColor = [System.Drawing.Color]::Red
            $lblResult.Text = 'Неверно'
        }

        Reset-ButtonColors
        if ($selectedIndex -eq $q.CorrectIndex) {
            $this.BackColor = [System.Drawing.Color]::LightGreen
        } else {
            $this.BackColor = [System.Drawing.Color]::LightCoral
        }
    })
}

$btnNext.Add_Click({
    $script:CurrentQuestionIndex++
    Load-Question $script:CurrentQuestionIndex
})

$form.Add_FormClosing({
    Stop-AllGifTimers
    if ($script:CurrentMusic) { try { $script:CurrentMusic.Stop() } catch {} }
})

Show-Stage 'editor'
[void]$form.ShowDialog()
