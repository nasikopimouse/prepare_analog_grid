<#
#	Script Name		: prepare_analog_grid.ps1
#	Description		: This script is used to prepare analog grid report files for
#						further processing.
#						Prepare single report file or merge multiple report files.
#   Version			: 0.1a
#	Written by		: mardibra
#	Disclaimer		: This script is provided as-is. No warranty.
#>

<#
	How to use:
	1. Put all analog grid report files into a folder.
	2. Put this script to the folder.
	3. Execute.
#>

param (
	[string]$InputPath, # Main analog grid report file
	[string]$IncludePath, # Additional analog grid report files
	[switch]$merge # Merge analog grid report files
)

[string]$file_utama = ""
[string]$filesignature = ""
[string[]]$daftar_file = @()
[string[]]$daftar_file_individual = @()
[string[]]$daftar_file_merge = @()

$template_fnam = "temp_"
$dir_output = "output"
$dir_merge = "merge"
$dir_individual_same = "individual_same"
$dir_individual_different = "individual_different"
$dir_source = "source"
$dir_source_same = "source_same"
$dir_source_different = "source_different"
$normal_header = "_headernormal"
$oneline_header = "_headeroneline"

$file_output_utama_normal = ""
$file_output_utama_oneline = ""

$dir_output_merge = "$dir_output\$dir_merge"
$dir_output_individual_same = "$dir_output\$dir_individual_same"
$dir_output_individual_different = "$dir_output\$dir_individual_different"
$dir_tidy_source = "$dir_source"
$dir_tidy_source_same = "$dir_source\$dir_source_same"
$dir_tidy_source_different = "$dir_source\$dir_source_different"

function New-Directories {
	$null = New-Item -ItemType Directory -Path $dir_output_merge -Force
	$null = New-Item -ItemType Directory -Path $dir_output_individual_same -Force
	$null = New-Item -ItemType Directory -Path $dir_output_individual_different -Force
	$null = New-Item -ItemType Directory -Path $dir_tidy_source -Force
	$null = New-Item -ItemType Directory -Path $dir_tidy_source_same -Force
	$null = New-Item -ItemType Directory -Path $dir_tidy_source_different -Force
}
function Test-InputPath {
	if ($InputPath -ne "") {
		$hasil = Test-AnalogGridFile -InputPath $script:inputpath
		if ($hasil) {
			$script:file_utama = $script:inputpath
			$script:daftar_file_merge += $script:inputpath
			$script:file_output_utama_normal = get-item $script:inputpath `
			| foreach-object `
			{ "$($script:dir_output_individual_same)\$($_.basename)$($script:normal_header)$($_.Extension)" }
			$script:file_output_utama_oneline = get-item $script:inputpath `
			| foreach-object `
			{ "$($script:dir_output_individual_same)\$($_.basename)$($script:oneline_header)$($_.Extension)" }
			$script:filesignature = get-content -path $script:inputpath `
			| foreach-object { if ($_ -match '^Time;') { $_ } }
		}
		return $hasil
	}
	else {
		return $false
	}
}

function Test-IncludePath {
	$files = $null
	try {
		$files = get-childitem $IncludePath
	}
	catch {
		write-output("Something is wrong: $_")
		return $false
	}
	if (($script:IncludePath -ne "") -and ($null -ne $files)) {
		foreach ($berkas in $files) {
			if (Test-AnalogGridFile -InputPath $berkas) {
				$script:daftar_file += $berkas.fullname
				$signature = get-content $berkas.fullname | foreach-object { if ($_ -match '^Time;') { $_ } }
				if ($signature -eq $script:filesignature) {
					$script:daftar_file_merge += $berkas.fullname
				}
				else {
					$script:daftar_file_individual += $berkas.fullname
				}
			}
		}
		return $true
	}
	else {
		return $false
	}
}

function Test-AnalogGridFile {
	param (
		[string]$InputPath
	)
	if ($inputPath -eq "") {
		return $false
	}
	$header_name = "SPPA-T3000;"
	$header1_name = "Analog Grid Report"
	$line = 0
	$check1 = get-content -path $inputpath | foreach-object {
		$line++; 
		if (($_ -match $header_name) -and ($line -eq 1)) {
			$true
		}
		else {
			$false
		}
	}
	$line = 0
	$check2 = return get-content -path $inputpath | foreach-object {
		$line++; 
		if (($_ -match $header1_name) -and ($line -eq 2)) {
			$true
		}
		else {
			$false
		}
	}
	if ($check1 -and $check2) {
		$script:filesignature = get-content -path $inputpath `
		| foreach-object { if ($_ -match '^Time;') { $_ } }
		return $true
	}
	else {
		return $false
	}
}

function Set-SingleAnalogGrid {
	param (
		[string]$InputPath,
		[switch]$onefile,
		[switch]$new_output
	)
	if (-not (Test-analogGridFile $InputPath)) {
		write-output("Input path is not valid analog grid report file.")
		return
	}
	$berkas = get-item $InputPath
	$header_description_single = "Time;"
	$header_description_single += ((get-content $inputpath | foreach-object {
				if ($_ -match '^\s*([560] 0[A-Z]{3}[0-9]{2}[^;]*);([^;]*);' +
					'[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;([^;]*);[^;]*;') `
				{ "($($matches[1]))($($matches[3])|$($matches[2]));" } }).trim() -join '')
	$header_description = ";"
	$header_description += ((get-content $inputpath | foreach-object {
				if ($_ -match '^\s*[560] 0[A-Z]{3}[0-9]{2}[^;]*;([^;]*);' +
					'[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;') `
				{ "$($matches[1]);" } }).trim() -join '')
	$file_buffer_normal = "$header_description`r`n"
	$start_recording = $false
	get-content $inputpath | foreach-object { if ($_ -match '^Time;') { $start_recording = $true };
		if ($start_recording) { $file_buffer_normal += "$_`r`n" } }
	$file_buffer_oneline = "$header_description_single`r`n"
	$start_recording = $false
	get-content $inputpath | foreach-object { 
		if ($_ -match '^\d{2,4}[/.-]\d{2}[/.-]\d{2}') { $start_recording = $true };
		if ($start_recording) { $file_buffer_oneline += "$_`r`n" } 
	}
	$template_fnam = $script:template_fnam
	if ($onefile) {
		$template_fnam = ""
	}
	if ($new_output) {
		set-content -path "$($template_fnam)$($berkas.basename)$($normal_header)$($berkas.Extension)"`
			-value $file_buffer_normal
		set-content -path "$($template_fnam)$($berkas.basename)$($oneline_header)$($berkas.Extension)"`
			-value $file_buffer_oneline
	}
}

function set-sameanaloggrid {
	$template_fnam = $script:template_fnam
	$script:daftar_file_merge | foreach-object { $berkas = get-item $_;
		copy-item -path $berkas.FullName -destination $dir_tidy_source_same -force;
		Set-SingleAnalogGrid -InputPath $berkas.fullname -new_output;
		rename-item -path "$($template_fnam)$($berkas.basename)$($normal_header)$($berkas.Extension)" `
			-newname "$($berkas.basename)$($normal_header)$($berkas.Extension)" -force;
		move-item -path "$($berkas.basename)$($normal_header)$($berkas.Extension)" `
			-destination $dir_output_individual_same -force;
		rename-item -path "$($template_fnam)$($berkas.basename)$oneline_header$($berkas.Extension)" `
			-newname "$($berkas.basename)$($oneline_header)$($berkas.Extension)" -force;
		move-item -path "$($berkas.basename)$($oneline_header)$($berkas.Extension)" `
			-destination $dir_output_individual_same -force;
	}
}

function set-differentanaloggrid {
	$template_fnam = $script:template_fnam
	$script:daftar_file_individual | foreach-object { $berkas = get-item $_;
		copy-item -path $berkas.FullName -destination $dir_tidy_source_different -force;
		Set-SingleAnalogGrid -InputPath $berkas.fullname -new_output;
		rename-item -path "$($template_fnam)$($berkas.basename)$($normal_header)$($berkas.Extension)" `
			-newname "$($berkas.basename)$($normal_header)$($berkas.Extension)" -force;
		move-item -path "$($berkas.basename)$($normal_header)$($berkas.Extension)" `
			-destination $dir_output_individual_different -force;
		rename-item -path "$($template_fnam)$($berkas.basename)$($oneline_header)$($berkas.Extension)" `
			-newname "$($berkas.basename)$($oneline_header)$($berkas.Extension)" -force;
		move-item -path "$($berkas.basename)$($oneline_header)$($berkas.Extension)" `
			-destination $dir_output_individual_different -force;
	}
}

function Initialize-Contents {
	new-directories
	set-sameanaloggrid
	set-differentanaloggrid
}

if (test-inputpath) {
	if (test-includepath) {
		if ($merge) {
			# merge mode
			Initialize-Contents
			$script:file_output_utama_normal = get-item $script:inputpath `
			| foreach-object `
			{ "$($script:dir_output_individual_same)\$($_.basename)$($script:normal_header)$($_.Extension)" }
			$script:file_output_utama_oneline = get-item $script:inputpath `
			| foreach-object `
			{ "$($script:dir_output_individual_same)\$($_.basename)$($script:oneline_header)$($_.Extension)" }

			# normal header
			get-content -path $script:file_output_utama_normal `
			| foreach-object { if (($_ -notmatch '^\d{2,4}[/.-]\d{2}[/.-]\d{2}') -and ($_ -notmatch '^\s*$')) { $_ } } `
			| set-content -path "$($script:file_output_utama_normal)_merge.csv"
			$semuaberkas = get-childitem -literalpath ".\$($script:dir_output_individual_same)\" `
				-filter "*${script:normal_header}.csv" -file
			foreach ($berkas in $semuaberkas) {
				if ($berkas.fullname -ne $script:file_output_utama_normal) {
					get-content -literalpath $berkas.fullname `
					| foreach-object { if ($_ -match '^\d{2,4}[/.-]\d{2}[/.-]\d{2}') { $_ } } `
					| sort-object | add-content -path "$($script:file_output_utama_normal)_merge_temp.csv"
				}
			}
			$data = [PSCustomObject[]]@{}
			get-content -path "$($script:file_output_utama_normal)_merge_temp.csv" `
			| ForEach-Object { if ($_ -match '^(\d{2,4}[/.-]\d{2}[/.-]\d{2}[^;]*)(;.*?$)') `
				{ $data += [PSCustomObject]@{datetime = [datetime]$matches[1]; isi = $matches[2] } } }
			$data_string = $null
			$data_string += ($data | sort-object -Property datetime | ForEach-Object { "{0}{1}" -f $_.datetime, $_.isi }) 
			$datalama = ""
			$data_string | foreach-object { if ($_ -ne $datalama) { $datalama = $_; $_ } } `
			| add-content -path "$($script:file_output_utama_normal)_merge.csv"
			remove-item -path "$($script:file_output_utama_normal)_merge_temp.csv"

			# oneline header
			get-content -path $script:file_output_utama_oneline `
			| foreach-object { if (($_ -notmatch '^\d{2,4}[/.-]\d{2}[/.-]\d{2}') -and ($_ -notmatch '^\s*$')) { $_ } } `
			| set-content -path "$($script:file_output_utama_oneline)_merge.csv"
			$semuaberkas = get-childitem -literalpath ".\$($script:dir_output_individual_same)\" `
				-filter "*${script:oneline_header}.csv" -file
			foreach ($berkas in $semuaberkas) {
				if ($berkas.fullname -ne $script:file_output_utama_oneline) {
					get-content -literalpath $berkas.fullname `
					| foreach-object { if ($_ -match '^\d{2,4}[/.-]\d{2}[/.-]\d{2}') { $_ } } `
					| sort-object | add-content -path "$($script:file_output_utama_oneline)_merge_temp.csv"
				}
			}
			$data = [PSCustomObject[]]@{}
			get-content -path "$($script:file_output_utama_oneline)_merge_temp.csv" `
			| ForEach-Object { if ($_ -match '^(\d{2,4}[/.-]\d{2}[/.-]\d{2}[^;]*)(;.*?$)') `
				{ $data += [PSCustomObject]@{datetime = [datetime]$matches[1]; isi = $matches[2] } } }
			$data_string = $null
			$data_string += ($data | sort-object -Property datetime `
				| ForEach-Object { "{0}{1}" -f $_.datetime, $_.isi }) 
			$datalama = ""
			$data_string | foreach-object { if ($_ -ne $datalama) { $datalama = $_; $_ } } `
			| add-content -path "$($script:file_output_utama_oneline)_merge.csv"
			remove-item -path "$($script:file_output_utama_oneline)_merge_temp.csv"
		}
		else {
			# multiple file mode, but not merge
			initialize-contents
		}
	}
	else {
		# single file mode
		Set-SingleAnalogGrid -InputPath $script:inputpath -onefile -new_output
	}
}
