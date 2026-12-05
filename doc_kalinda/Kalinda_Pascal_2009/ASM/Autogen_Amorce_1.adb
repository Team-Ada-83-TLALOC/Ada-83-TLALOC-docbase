with TEXT_IO; use TEXT_IO;
procedure AUTOGEN_AMORCE_1 is
  FICHS: FILE_TYPE;
  package ES_INT is new INTEGER_IO( INTEGER ); use ES_INT;
begin
  CREATE(FICHS, OUT_FILE, "ENTREE.asm");

  PUT_LINE(FICHS, ";  SYNTAXE NASM");				-- Assembler avec NASM
  NEW_LINE(FICHS);
--###################################################################################################
--  x1_0000 .. x1_000F
		-- Saut au start code (x1_0000) et alignement de GDT
  PUT_LINE(FICHS, "  SECTION .text");				-- mode réel
  PUT_LINE(FICHS, "  BITS 16");				-- mode réel
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "ENTREE:");
  PUT_LINE(FICHS, "  jmp .START");				-- x1_0000..x1_0002 : 3 octets : Saut au début du code après tables
  PUT_LINE(FICHS, "  db 0");				-- x1_0003..x1_0003 : 1 octet d"alignement 
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  BITS 32");				-- l'instruction qui suit est exploitée en mode 32 bits
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  jmp .FlushRet");				-- x1_0004..x1_0008 : 5 octets : Saut de retour (en 32bits) 
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  BITS 16");				-- instructions suivantes en mode réel 16 bits
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  dw 0");				-- x1_0009..x1_000A : 2 octets d"alignement 
  PUT_LINE(FICHS, "  dd 0");				-- x1_000B..x1_000E : 4 octets d"alignement 
  PUT_LINE(FICHS, "  iret");				-- x1_000F..x1_000F : 1 octet : Un iret pour les interruptions
--###################################################################################################
--  x1_0010 .. x1_0037
		-- TABLE GDT EN x1_0010
  PUT_LINE(FICHS, "  dd 0x00000000, 0x00000000");			-- x1_0010..x1_0017 : descripteur nul GDT[0] 
  PUT_LINE(FICHS, "  dw 0xFFFF, 0x0000");			-- x1_0018..x1_001B : descripteur GDT[1] lim = xFFFF, bas_0_15 = x0000 
  PUT_LINE(FICHS, "  db 0x00, 0x92, 0xCF, 0x00");			-- x1_001C..x1_001F : descripteur GDT[1] bas_23_16 = x00, Data RW, P, S, G, 32, bas_24_31 = x00 
  PUT_LINE(FICHS, "  dw 0xFFFF, 0x0000");			-- x1_0020..x1_0023 : descripteur GDT[2]  lim = xFFFF, bas_0_15 = x0000 
  PUT_LINE(FICHS, "  db 0x00, 0x9A, 0xCF, 0x00");			-- x1_0024..x1_0027 : descripteur GDT[2] bas_23_16 = x00, Code RE, P, S, G, 32, bas_24_31 = x00 
  PUT_LINE(FICHS, "  dw 0xFFFF, 0x0400");			-- x1_0028..x1_002B : descripteur GDT[3] lim = xFFFF, bas_0_15 = x0400 
  PUT_LINE(FICHS, "  db 0x00, 0x92, 0x00, 0x00");			-- x1_002C..x1_002F : descripteur GDT[3] bas_23_16 = x00, Data RW, P, S, nG, 16, bas_24_31 = x00 
  PUT_LINE(FICHS, "  dw 0xFFFF, 0x0000");			-- x1_0030..x1_0033 : descripteur GDT[4]  lim = xFFFF, bas_0_15 = x0000 
  PUT_LINE(FICHS, "  db 0x00, 0x9A, 0x00, 0x00");			-- x1_0034..x1_0037 : descripteur GDT[4] bas_23_16 = x00, Code RE, P, S, nG, 16, bas_24_31 = x00 
--###################################################################################################
  PUT_LINE(FICHS, "  dd 0, 0");				-- x1_0038..x1_003F : Alignement en x1_0040
--###################################################################################################
 		-- CONTENU DU GDTR  x1_0040
  PUT_LINE(FICHS, ".GDTR:");
  PUT_LINE(FICHS, "  dw 0xFFFF");				-- x1_0040..x1_0041 : Limite xFFFF
  PUT_LINE(FICHS, "  dd 0x00010010");			-- x1_0042..x1_0045 : Base de GDT
--###################################################################################################
  PUT_LINE(FICHS, "  dw 0x0000");				-- x1_0046..x1_0047 : Alignement au mot
--###################################################################################################
		-- CONTENU DU IDTR DE MODE PROTEGE  x1_0048
  PUT_LINE(FICHS, ".IDTRp:");
  PUT_LINE(FICHS, "  dw 0xFFFF");				-- x1_0048..x1_0049 : Limite xFFFF 
  PUT_LINE(FICHS, "  dd 0x00010050");			-- x1_004A..x1_004D : Base de IDT protégé 
--###################################################################################################
  PUT_LINE(FICHS, "  dw 0");				-- x1_004E..x1_004F : Alignement 
--###################################################################################################
--  x1_0050 .. x1_084F   
-- Table des 256 vecteurs d"interruption en mode protégé (Interrupt gates vers la routine vide en iret) 
  for N in 0..255 loop
    PUT_LINE( FICHS, "  dw 0x000F, 0x0010, 0x8E00, 0x0001" );
  end loop;
--###################################################################################################
--  x1_084F ..   
-- Code de boot    
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, ".START:");
  -- Préparer le passage en mode protégé 
  PUT_LINE(FICHS, "  mov ax, 0x0011");				-- Mode video N&B 
  PUT_LINE(FICHS, "  int  0x10");				-- Int BIOS EGA/VGA 
  PUT_LINE(FICHS, "  mov si, 0x1000");				-- pour mettre ds à 0x1000 (il est à x40 pour le BIOS) 
  PUT_LINE(FICHS, "  mov ds, si");				-- move ds, si 
  PUT_LINE(FICHS, "  db 0x66, 0x67, 0x0F, 0x01, 0x15, 0x40, 0x00, 0x00, 0x00"); 	-- lgdt 
  PUT_LINE(FICHS, "  mov  edi, cr0");				-- mov edi, cr0 
  PUT_LINE(FICHS, "  or  di, 1");				-- Pour un or en 32 bits (on est en mode réel 16 bits 
  PUT_LINE(FICHS, "  mov  cr0, edi");				-- mov cr0, edi passe en mode protégé 
  PUT_LINE(FICHS, "  db 0x66, 0xEA");				-- Jmp pour vider le pipeline processeur et charger CS:IP on est encore en 16 bits 
  PUT_LINE(FICHS, "  dd 0x00010004");				-- Jmp pour vider le pipeline processeur et charger CS:IP on est encore en 16 bits 
  PUT_LINE(FICHS, "  dw 0x0010");				-- Jmp pour vider le pipeline processeur et charger CS:IP on est encore en 16 bits 
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  BITS 32");				-- Ici on est en mode protégé 32 bits data 32 bits adresse
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, ".FlushRet:");
  PUT_LINE(FICHS, "  cli");
  PUT_LINE(FICHS, "  mov ax, 8");				-- ax := valeur pour le sélecteur de segment 1 de la GDT (page 11-10 ¤11.2.2 pentium) 
  PUT_LINE(FICHS, "  mov ds, ax");				-- move ds, ax 
  PUT_LINE(FICHS, "  mov es, ax");				-- move es, ax 
  PUT_LINE(FICHS, "  mov fs, ax");				-- move fs, ax 
  PUT_LINE(FICHS, "  mov gs, ax");				-- move gs, ax 
  PUT_LINE(FICHS, "  mov ss, ax");				-- move ss, ax 
  PUT_LINE(FICHS, "  mov esp, 0x00400000");			-- Positionner le pointeur de pile en 4Mo 
  PUT_LINE(FICHS, "  lidt [IDTRp]");				-- lidt protégé en 32d:32a bits 
  PUT_LINE(FICHS, "  jmp _Boot");				-- Démarrer le code 32 bits en langage de haut niveau 
  NEW_LINE(FICHS);
  PUT_LINE(FICHS, "  extern _Boot");				-- Point de lancement
  CLOSE(FICHS);
end;