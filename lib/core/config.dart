/// ID del cliente OAuth web del proyecto Firebase (no es secreto). Lo necesita
/// el inicio de sesión con Google en Android para obtener el token de Firebase.
/// Sale de android/app/google-services.json (oauth_client con client_type 3).
const idClienteWeb = '82833221607-3g38a82ve0hno64p9hs91u05krrmkddc.apps.googleusercontent.com';

/// Clave pública VAPID para avisos web (Firebase Console > Configuración del
/// proyecto > Cloud Messaging > Certificados push web). No es secreta.
/// Vacía = los avisos web quedan desactivados.
const claveVapidWeb = 'BDxOftprCCMkvLTM2P4vhDNeQAsi9CXzf2TdTHjrTGNfWUvMZrPr_8fPa_mouF7W6swO7vomDPIrgAPDpVTvtHM';
