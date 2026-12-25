package com.yeditepe.clubs.service;

import com.google.firebase.auth.AuthErrorCode;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.UserRepository;
import org.springframework.stereotype.Component;

import java.util.Optional;

/**
 * Öğrenci numarasının kime ait olduğuna karar verir. Kural: <b>numara, e-postasını doğrulamış hesaba aittir.</b>
 * <p>
 * E-posta adresi numarayı içermediği için numara bir beyandır. Yanlış yazılmış (hiç doğrulanamayacak) bir e-postayla
 * açılan hesap numarayı sonsuza dek kilitlemesin diye, numarayı tutan hesabın e-postası doğrulanmamışsa o kayıt
 * serbest bırakılır ve numara yeni hesaba geçer. E-postası doğrulanmış bir hesabın numarası asla devredilmez.
 */
@Component
public class StudentNumberPolicy {
    private final UserRepository users;
    private final FirebaseAuth firebaseAuth;
    private final AppProperties props;

    public StudentNumberPolicy(UserRepository users, FirebaseAuth firebaseAuth, AppProperties props) {
        this.users = users;
        this.firebaseAuth = firebaseAuth;
        this.props = props;
    }

    /**
     * {@code claimantUid} hesabı için numarayı ayırır. Numara başka bir hesapta kayıtlıysa ve o hesap serbest
     * bırakılabilirse (bkz. sınıf açıklaması) eski kayıt silinir; değilse 409 döner.
     */
    public void claim(String number, String claimantUid) {
        Optional<User> holder = users.findByStudentNumber(number).filter(h -> !h.id().equals(claimantUid));
        if (holder.isEmpty()) return;
        if (!isReleasable(holder.get())) throw ApiException.conflict(ErrorMessages.STUDENT_NUMBER_TAKEN);
        // Doğrulanmamış hesap diğer uçlara erişemediği için bağlı başka kaydı (plan, başvuru, yoklama) yoktur.
        users.deleteById(holder.get().id());
    }

    private boolean isReleasable(User holder) {
        // E-posta doğrulaması zorunlu değilse "doğrulanmamış" bir anlam taşımaz; hiçbir kayıt devralınmaz.
        if (!props.requireEmailVerification() || holder.isClub()) return false;
        try {
            return !firebaseAuth.getUser(holder.id()).isEmailVerified();
        } catch (FirebaseAuthException e) {
            // Firebase'de hesap yoksa kayıt yetimdir. Başka bir hatada (ağ vb.) güvenli tarafta kal: devretme.
            return e.getAuthErrorCode() == AuthErrorCode.USER_NOT_FOUND;
        }
    }
}
