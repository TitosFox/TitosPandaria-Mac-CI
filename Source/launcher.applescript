on run
    try
        set workerPath to POSIX path of (path to resource "launcher-mac.sh")
        set commandBase to "/bin/bash " & quoted form of workerPath
        set choice to choose from list {"Jugar", "Ver progreso", "Generar diagnostico", "Salir"} with title "TitosPandaria HD" with prompt "Apple Silicon Edition" default items {"Jugar"} OK button name "Continuar" cancel button name "Salir"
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
            if statusText is not "GAME_PRESENT" then
                display dialog "La primera vez se descargaran unos 37 GB. Recomendamos conexion Wi-Fi estable, 45 GB libres y mantener el Mac conectado a la corriente. Si se interrumpe, vuelve a pulsar Jugar." with title "TitosPandaria HD" buttons {"Cancelar", "Instalar"} default button "Instalar" cancel button "Cancelar"
            end if
            display dialog "Se va a abrir el juego. La primera vez puede necesitar preparar Wine y Rosetta. No abras otra copia mientras se prepara." with title "TitosPandaria HD" buttons {"Cancelar", "Jugar"} default button "Jugar" cancel button "Cancelar"
            do shell script "/usr/bin/nohup " & commandBase & " play </dev/null >/dev/null 2>&1 &"
        end if
    on error errText number errNumber
        if errNumber is not -128 then display dialog "No se pudo completar la operacion. Prueba Generar diagnostico desde el lanzador." with title "TitosPandaria HD" buttons {"Aceptar"} default button 1
    end try
end run
