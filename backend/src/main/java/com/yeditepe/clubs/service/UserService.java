package com.yeditepe.clubs.service;

import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.RegisterStudentRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.UserRepository;
import com.yeditepe.clubs.security.AuthUser;
import com.yeditepe.clubs.util.StudentNumbers;
import com.yeditepe.clubs.util.Texts;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import java.util.Locale;
import java.util.Optional;

@Service
public class UserService {
    private final UserRepository users;
    private final AppProperties props;
    private final StudentNumberPolicy numbers;

    public UserService(UserRepository users, AppProperties props, StudentNumberPolicy numbers) {
        this.users = users;
        this.props = props;
        this.numbers = numbers;
    }

    /** E-postası doğrulanmış (ayar açıksa) ve profili kayıtlı kullanıcı. */
    public User requireProfile(AuthUser auth) {
        if (props.requireEmailVerification() && !auth.emailVerified()) {
            throw ApiException.forbidden(ErrorMessages.EMAIL_NOT_VERIFIED);
        }
        return users.findById(auth.uid()).orElseThrow(() -> ApiException.notFound(ErrorMessages.PROFILE_NOT_FOUND));
    }

    /**
     * Öğrenci profilini oluşturur. Hesap, okul alan adındaki ({@code isim.soyisim@std...}) bir e-postaya
     * sahip olmalıdır; e-posta istemciden değil Firebase token'ından okunur.
     * <p>
     * Dikkat: e-posta öğrenci numarasını içermediğinden numara istemcinin beyanıdır ve burada
     * okul kayıtlarıyla doğrulanamaz. Numara tekildir; e-postasını doğrulamış hesap numarayı korur,
     * doğrulanmamış hesabın tuttuğu numara yeni kayda geçer ({@link StudentNumberPolicy}). E-posta doğrulaması
     * burada beklenmez (kayıt akışı doğrulamadan önce çalışır); diğer tüm uçlar bunu ister.
     */
    public User registerStudent(AuthUser auth, RegisterStudentRequest request) {
        Optional<User> existing = users.findById(auth.uid());
        if (existing.isPresent()) return existing.get();

        String email = auth.email() == null ? "" : auth.email().toLowerCase(Locale.ROOT);
        String suffix = "@" + props.studentEmailDomain().toLowerCase(Locale.ROOT);
        if (email.length() <= suffix.length() || !email.endsWith(suffix)) {
            throw ApiException.forbidden(ErrorMessages.SCHOOL_EMAIL_ONLY);
        }

        String number = Texts.strip(request.studentNumber());
        if (!StudentNumbers.isValid(number)) throw ApiException.badRequest(ErrorMessages.INVALID_STUDENT_NUMBER);
        numbers.claim(number, auth.uid());   // doğrulanmamış bir hesabın tuttuğu numara serbest bırakılır; aksi halde 409

        User student = new User(auth.uid(), UserRole.STUDENT, Texts.strip(request.fullName()), email, number,
                Texts.strip(request.department()), null);
        try {
            return users.save(student);
        } catch (DuplicateKeyException e) {
            throw ApiException.conflict(ErrorMessages.STUDENT_NUMBER_TAKEN);
        }
    }

    public Optional<User> findStudentById(String uid) {
        return users.findById(uid).filter(u -> u.isStudent() && u.studentNumber() != null);
    }

    public Optional<User> findByStudentNumber(String number) {
        return users.findByStudentNumber(number);
    }
}
