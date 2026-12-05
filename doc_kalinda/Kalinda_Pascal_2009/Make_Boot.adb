with TEXT_IO, DIRECT_IO;
use  TEXT_IO;
--|-------------------------------------------------------------------------------------------------
--|	Procedure make_boot
procedure MAKE_BOOT is
   
  type U1	is new INTEGER range 0..255; for U1'SIZE use 8;
  type BLOC	is array(1..512) of U1;
  package ES_BLOCS	is new DIRECT_IO( BLOC ); use ES_BLOCS;
   
  FICH_EXE		: ES_BLOCS.FILE_TYPE;
  FICHIMAGE		: ES_BLOCS.FILE_TYPE;		--| Fichier image du support bootable
   
  B	: BLOC	:= (others=>16#CC#);  
  ERREUR	: exception;
   
  RÉPONSE	: STRING(1..8);
  L_RÉPONSE	: NATURAL;
   
  NBBLOCSENTÊTE		: constant := 2;			--| Valeur pour coff (Windows)
   
begin
  --OPEN( FICHIMAGE, OUT_FILE, "\\.\H:" );			--| Ouvrir le fichier image
  OPEN( FICHIMAGE, OUT_FILE, "kalinda.img" );			--| Ouvrir le fichier image
   
  --|	Lanceur de chargeur au premier bloc (1 Ada, 0 floppy)
   
  OPEN ( FICH_EXE, IN_FILE, "amorce_0.exe" );			--| Ouvrir le fichier de code du chargeur
  READ ( FICH_EXE, B ); CLOSE ( FICH_EXE );			--| Lire le bloc et fermer le fichier du chargeur
  B(511):= 16#55#; B(512):= 16#AA#;				--| Le mot magique qui marque un bloc de boot (sur disque dur en principe mais assurer sur disquette) !
  WRITE( FICHIMAGE, B );				--| Ecrire le bloc d'amorçage
  PUT_LINE( "Amorce 0 : fait" );
   
  --|	Code système
   
  OPEN( FICH_EXE, IN_FILE, "Systeme_x86.exe" );			--| Ouvrir le fichier de code système
  declare
    NBBLOCSCODE	: NATURAL := NATURAL(SIZE( FICH_EXE )) - NBBLOCSENTÊTE;		--| Nombre de blocs de code (les blocs d'entête sont décomptés
    TAILLEKO	: NATURAL := NATURAL(NBBLOCSCODE) / 2;
  begin
    PUT_LINE ( "Fichier de code Systeme : " & NATURAL'IMAGE(NBBLOCSCODE) & " blocs(" & Natural'IMAGE(TAILLEKO) & " Ko)" ); NEW_LINE;
    PUT( "transfert... " );
    SET_INDEX ( FICH_EXE, NBBLOCSENTÊTE+1 );			--| Se placer sur le bloc post entête
    for NB in 1..NBBLOCSCODE loop				--| Pour tous les blocs du code système
      READ( FICH_EXE, B ); WRITE( FICHIMAGE, B );			--| Tranférer
    end loop;
  END;
  CLOSE ( FICH_EXE );				--| Fermer le fichier de code système
  PUT_LINE ( "fait" );
  
   --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
   
  CLOSE( FICHIMAGE );
  DELAY(1.0);
exception
  when ERREUR =>
    PUT_LINE ( "Termine avec erreur, faire (ret)" );
    CLOSE ( FICHIMAGE );
    GET_LINE ( RÉPONSE, L_RÉPONSE );
end MAKE_BOOT;
