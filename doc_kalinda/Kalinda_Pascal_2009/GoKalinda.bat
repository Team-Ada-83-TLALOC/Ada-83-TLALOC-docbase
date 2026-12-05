SET SDL_VIDEODRIVER=windib
SET SDL_AUDIODRIVER=dsound
SET QEMU_AUDIO_DRV=dsound
SET QEMU_AUDIO_LOG_TO_MONITOR=0
qemu.exe -S -s -L . -m 8 -hda kalinda.img
C:\Windows\system32\CMD.EXE

