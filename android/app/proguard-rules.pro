# jaudiotagger looks up its tag frame and field classes by name at runtime, so release shrinking must keep them.
-keep class org.jaudiotagger.** { *; }

# Desktop-only classes jaudiotagger refers to for artwork editing; never used on Android.
-dontwarn java.awt.**
-dontwarn javax.imageio.**
-dontwarn javax.swing.**
-dontwarn org.jaudiotagger.**
