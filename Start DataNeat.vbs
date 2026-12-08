Set shell = CreateObject("WScript.Shell")
Set files = CreateObject("Scripting.FileSystemObject")
folder = files.GetParentFolderName(WScript.ScriptFullName)

installed = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\Programs\DataNeat\DataNeat.exe"
localExe = folder & "\local\dist\DataNeat\DataNeat.exe"
pythonw = folder & "\local\.venv\Scripts\pythonw.exe"
app = folder & "\local\app.py"

If files.FileExists(installed) Then
  shell.Run """" & installed & """", 1, False
ElseIf files.FileExists(localExe) Then
  shell.Run """" & localExe & """", 1, False
ElseIf files.FileExists(pythonw) Then
  shell.Run """" & pythonw & """ """ & app & """", 0, False
Else
  MsgBox "DataNeat is not installed. Run Setup DataNeat.vbs, then Install DataNeat.vbs.", 16, "DataNeat"
End If
