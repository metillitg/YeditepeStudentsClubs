package com.yeditepe.clubs.service;

import com.google.firebase.auth.AuthErrorCode;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;
import com.yeditepe.clubs.domain.ClubApplication;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.RegisterStudentRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.repository.ClubApplicationRepository;
import com.yeditepe.clubs.repository.RsvpRepository;
import com.yeditepe.clubs.repository.UserRepository;
import com.yeditepe.clubs.security.AuthUser;
import com.yeditepe.clubs.util.Texts;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.util.Optional;

/** Öğrencinin kendi hesabı: profil düzenleme ve hesap silme (bağlı kayıtlarla birlikte). */
@Service
public class AccountService {
    private final UserRepository users;
    private final RsvpRepository rsvps;
    private final ClubApplicationRepository applications;
    private final AttendanceRepository attendance;
    private final FirebaseAuth firebaseAuth;
    private final StudentNumberPolicy numbers;

    public AccountService(UserRepository users, RsvpRepository rsvps, ClubApplicationRepository applications,
                          AttendanceRepository attendance, FirebaseAuth firebaseAuth, StudentNumberPolicy numbers) {
        this.users = users;
        this.rsvps = rsvps;
        this.applications = applications;
        this.attendance = attendance;
        this.firebaseAuth = firebaseAuth;
        this.numbers = numbers;
    }

    /** Profili günceller; öğrencinin QR yoklamaları ve başvuruları da yeni numara ve ada geçer. */
    public User updateProfile(User student, RegisterStudentRequest request) {
        String number = request.studentNumber();
        numbers.claim(number, student.id());
        User updated;
        try {
            updated = users.save(new User(student.id(), student.role(), Texts.strip(request.fullName()), student.email(),
                    number, Texts.strip(request.department()), student.clubId()));
        } catch (DuplicateKeyException e) {
            throw ApiException.conflict(ErrorMessages.STUDENT_NUMBER_TAKEN);
        }
        if (!number.equals(student.studentNumber())) clearNameOnManualRecords(student.studentNumber());
        for (AttendanceRecord r : attendance.findByUserId(student.id())) {
            try {
                attendance.save(new AttendanceRecord(r.id(), r.eventId(), r.userId(), number, updated.fullName(), r.checkedInAt(), r.method()));
            } catch (DuplicateKeyException e) {
                attendance.deleteById(r.id());   // Doğru numara bu etkinliğe zaten elle eklenmiş; tek kayıt kalır.
            }
        }
        for (ClubApplication a : applications.findByUserId(student.id())) {
            applications.save(new ClubApplication(a.id(), a.clubId(), a.userId(), number, updated.fullName(), a.answers(), a.submittedAt()));
        }
        return updated;
    }

    /**
     * Hesabı ve kişisel verileri siler. Profili olmayan veya e-postası doğrulanmamış hesap da silinebilir.
     * Firebase hesabı en son silinir: bir adım başarısız olursa kullanıcı aynı oturumla tekrar deneyebilir.
     */
    public void delete(AuthUser auth) {
        Optional<User> profile = users.findById(auth.uid());
        if (profile.filter(User::isClub).isPresent()) throw ApiException.forbidden(ErrorMessages.CLUB_ACCOUNT_DELETE);

        rsvps.deleteByUserId(auth.uid());
        applications.deleteByUserId(auth.uid());
        attendance.deleteByUserId(auth.uid());
        profile.map(User::studentNumber).ifPresent(this::clearNameOnManualRecords);
        users.deleteById(auth.uid());
        try {
            firebaseAuth.deleteUser(auth.uid());
        } catch (FirebaseAuthException e) {
            if (e.getAuthErrorCode() != AuthErrorCode.USER_NOT_FOUND) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, ErrorMessages.ACCOUNT_DELETE_FAILED);
            }
        }
    }

    /** Kulübün elle girdiği numara kulübün kaydıdır ve kalır; yalnızca hesaptan gelen ad kaldırılır. */
    private void clearNameOnManualRecords(String number) {
        for (AttendanceRecord r : attendance.findByStudentNumberAndMethod(number, CheckInMethod.MANUAL)) {
            attendance.save(new AttendanceRecord(r.id(), r.eventId(), r.userId(), r.studentNumber(), "", r.checkedInAt(), r.method()));
        }
    }
}
