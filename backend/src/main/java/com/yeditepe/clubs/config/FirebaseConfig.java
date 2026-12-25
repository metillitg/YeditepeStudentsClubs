package com.yeditepe.clubs.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.auth.FirebaseAuth;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.io.IOException;

/**
 * Firebase Admin SDK, GOOGLE_APPLICATION_CREDENTIALS ortam değişkeninde gösterilen
 * servis hesabı JSON'unu kullanır (Firebase Console → Proje ayarları → Hizmet hesapları).
 */
@Configuration
public class FirebaseConfig {

    @Bean
    FirebaseApp firebaseApp() throws IOException {
        if (!FirebaseApp.getApps().isEmpty()) return FirebaseApp.getInstance();
        GoogleCredentials credentials;
        try {
            credentials = GoogleCredentials.getApplicationDefault();
        } catch (IOException e) {
            throw new IllegalStateException("""

                    Firebase kimlik bilgisi bulunamadı. Çözüm:
                      1) Firebase Console → Proje ayarları → Hizmet hesapları → "Yeni özel anahtar oluştur" ile JSON'u indirin.
                      2) GOOGLE_APPLICATION_CREDENTIALS ortam değişkenini bu dosyanın MUTLAK yoluna ayarlayın
                         (IntelliJ: Run → Edit Configurations → Environment variables;
                          terminal: export GOOGLE_APPLICATION_CREDENTIALS=/yol/serviceAccount.json).
                    """, e);
        }
        return FirebaseApp.initializeApp(FirebaseOptions.builder().setCredentials(credentials).build());
    }

    @Bean
    FirebaseAuth firebaseAuth(FirebaseApp app) {
        return FirebaseAuth.getInstance(app);
    }
}
