package com.yeditepe.clubs.service;

import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.google.firebase.auth.UserRecord;
import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.OrganizerKind;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.CreateClubAccountRequest;
import com.yeditepe.clubs.dto.response.CreatedClubResponse;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.ClubRepository;
import com.yeditepe.clubs.repository.UserRepository;
import com.yeditepe.clubs.util.Texts;
import org.springframework.stereotype.Service;

import java.util.Locale;

/** Kulüp / organizatör hesabı oluşturma (yönetici). Kulüpler kendi kendine kayıt olamaz. */
@Service
public class AdminClubService {
    private static final String DEFAULT_COLOR = "#2F5BEA";
    private static final String DEFAULT_SYMBOL = "person.3.fill";

    private final FirebaseAuth firebaseAuth;
    private final ClubRepository clubs;
    private final UserRepository users;

    public AdminClubService(FirebaseAuth firebaseAuth, ClubRepository clubs, UserRepository users) {
        this.firebaseAuth = firebaseAuth;
        this.clubs = clubs;
        this.users = users;
    }

    /** Firebase kullanıcısını (e-postası doğrulanmış) ve MongoDB'de kulüp + kullanıcı kayıtlarını oluşturur. */
    public CreatedClubResponse createClubAccount(CreateClubAccountRequest request) {
        String email = Texts.strip(request.email());
        String name = Texts.strip(request.name());
        OrganizerKind kind = request.kind() == null ? OrganizerKind.CLUB : request.kind();

        UserRecord firebaseUser;
        try {
            firebaseUser = firebaseAuth.createUser(new UserRecord.CreateRequest()
                    .setEmail(email).setPassword(request.password()).setEmailVerified(true).setDisplayName(name));
        } catch (FirebaseAuthException e) {
            throw ApiException.conflict(ErrorMessages.firebaseAccountFailed(e.getMessage()));
        }

        try {
            Club club = clubs.save(new Club(null, name, kind, Texts.strip(request.category()), "", "",
                    DEFAULT_COLOR, DEFAULT_SYMBOL, "", email, JoinForm.none()));
            users.save(new User(firebaseUser.getUid(), UserRole.CLUB, name, email.toLowerCase(Locale.ROOT), null, null, club.id()));
            return new CreatedClubResponse(club.id(), firebaseUser.getUid());
        } catch (RuntimeException e) {
            rollbackFirebaseUser(firebaseUser.getUid());   // yarım kalan hesabı geri al
            throw e;
        }
    }

    private void rollbackFirebaseUser(String uid) {
        try {
            firebaseAuth.deleteUser(uid);
        } catch (FirebaseAuthException ignored) {
            // Geri alma başarısızsa asıl hata zaten yukarıda fırlatılıyor.
        }
    }
}
