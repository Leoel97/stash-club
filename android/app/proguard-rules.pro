# Regole R8 per le build release di Stash Club.
# Flutter include automaticamente questo file quando compila in release.
#
# Google ML Kit (riconoscimento lingua e traduzione) trova i suoi componenti
# interni per riflessione: se R8 li rinomina o li rimuove, in release il
# riconoscimento va in NullPointerException e il traduttore non si registra
# (MissingPluginException). In debug funziona perché R8 non viene usato.

# Librerie ML Kit e parti di Google Play Services che usano
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.tasks.** { *; }
-keep class com.google.android.datatransport.** { *; }
-keep class com.google.firebase.components.** { *; }

# Plugin Flutter di ML Kit (lato Android)
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_translation.** { *; }
-keep class com.google_mlkit_language_id.** { *; }

-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
