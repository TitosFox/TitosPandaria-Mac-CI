on run
    try
        set workerPath to POSIX path of (path to resource "launcher-mac.sh")
        set commandBase to "/bin/bash " & quoted form of workerPath
        set choice to choose from list {"Jugar", "Cambiar carpeta del juego", "Ver progreso", "Generar diagnostico", "Salir"} with title "TitosPandaria HD" with prompt "Intel Edition" default items {"Jugar"} OK button name "Continuar" cancel button name "Salir"
        if choice is false then return
        if item 1 of choice is "Salir" then return
        if item 1 of choice is "Ver progreso" then
            set progressText to do shell script commandBase & " progress"
            display dialog progressText with title "TitosPandaria HD" buttons {"Aceptar"} default button 1
        else if item 1 of choice is "Generar diagnostico" then
            do shell script commandBase & " diagnose"
            display dialog "Se ha generado un informe sin datos de cuenta. Finder te mostrara el archivo para compartirlo si quieres." with title "TitosPandaria HD" buttons {"Aceptar"} default button 1
        else
            set statusText to do shell script commandBase & " status"
            set gameArg to ""
            if statusText is not "GAME_PRESENT" or item 1 of choice is "Cambiar carpeta del juego" then
                display dialog "Selecciona la carpeta del juego que ya tienes descargado, donde estan Wow-64.exe y Data. No se copiara ni descargara el juego." with title "TitosPandaria HD" buttons {"Cancelar", "Seleccionar"} default button "Seleccionar" cancel button "Cancelar"
                set gameFolder to choose folder with prompt "Selecciona la carpeta de TitosPandaria HD"
                set gameArg to " " & quoted form of (POSIX path of gameFolder)
            end if
            display dialog "Se va a abrir el juego. La primera vez descargara Wine si hace falta (unos 228 MB). No se descargara el juego. No abras otra copia mientras se prepara." with title "TitosPandaria HD" buttons {"Cancelar", "Jugar"} default button "Jugar" cancel button "Cancelar"
            do shell script "/usr/bin/nohup " & commandBase & " play" & gameArg & " </dev/null >/dev/null 2>&1 &"
        end if
    on error errText number errNumber
        if errNumber is not -128 then display dialog "No se pudo completar la operacion. Prueba Generar diagnostico desde el lanzador." with title "TitosPandaria HD" buttons {"Aceptar"} default button 1
    end try
end run
