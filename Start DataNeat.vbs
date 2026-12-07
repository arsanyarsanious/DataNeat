Set shell = CreateObject("WScript.Shell")
Set files = CreateObject("Scripting.FileSystemObject")
folder = files.GetParentFolderName(WScript.ScriptFullName)
pythonw = folder & "\local\.venv\Scripts\pythonw.exe"
app = folder & "\local\app.py"
If Not files.FileExists(pythonw) Then
  MsgBox "DataNeat is not set up yet. Run Setup DataNeat.vbs first.", 16, "DataNeat"
  WScript.Quit 1
End If
shell.Run """" & pythonw & """ """ & app & """", 0, False
