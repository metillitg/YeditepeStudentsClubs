package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.Answer;
import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.ClubApplication;
import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormField;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.AnswerRequest;
import com.yeditepe.clubs.dto.request.SubmitApplicationRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.ClubApplicationRepository;
import com.yeditepe.clubs.util.Texts;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

/** Uygulama içi kaydolma formu başvuruları. */
@Service
public class ApplicationService {
    private final ClubApplicationRepository applications;
    private final ClubService clubs;
    private final AccessPolicy access;
    private final Clock clock;

    public ApplicationService(ClubApplicationRepository applications, ClubService clubs, AccessPolicy access, Clock clock) {
        this.applications = applications;
        this.clubs = clubs;
        this.access = access;
        this.clock = clock;
    }

    /** Aynı öğrencinin tekrar başvurusu öncekini günceller. */
    public void submit(User student, String clubId, SubmitApplicationRequest request) {
        Club club = clubs.require(clubId);
        JoinForm form = club.joinForm();
        if (form == null || form.mode() != JoinFormMode.BUILT_IN) {
            throw ApiException.badRequest(ErrorMessages.CLUB_NOT_ACCEPTING_APPLICATIONS);
        }

        // Cevaplar soru kimliğiyle eşleşir (aynı metinli sorular karışmaz). Soru etiketleri sunucudaki tanımdan alınır; istemci yalnızca cevapları belirler.
        List<AnswerRequest> given = request.answers() == null ? List.of() : request.answers();
        List<Answer> answers = new ArrayList<>();
        for (JoinFormField field : form.fields()) {
            String value = given.stream()
                    .filter(a -> field.id().equals(a.fieldId()))
                    .map(a -> Texts.strip(a.value()))
                    .findFirst().orElse("");
            if (field.required() && value.isEmpty()) {
                throw ApiException.badRequest(ErrorMessages.requiredQuestionBlank(field.label()));
            }
            answers.add(new Answer(field.id(), field.label(), value));
        }

        String existingId = applications.findByClubIdAndUserId(clubId, student.id()).map(ClubApplication::id).orElse(null);
        try {
            applications.save(new ClubApplication(existingId, clubId, student.id(), student.studentNumber(),
                    student.fullName(), answers, clock.instant().truncatedTo(ChronoUnit.MILLIS)));
        } catch (DuplicateKeyException ignored) {
            // Eşzamanlı çift gönderim: ilki kazanır.
        }
    }

    /** Öğrencinin bu kulübe yaptığı başvuru; yoksa 404. */
    public ClubApplication mine(User student, String clubId) {
        return applications.findByClubIdAndUserId(clubId, student.id())
                .orElseThrow(() -> ApiException.notFound(ErrorMessages.APPLICATION_NOT_FOUND));
    }

    /** Kulüp, kendi kulübüne yapılan bir başvuruyu siler. Öğrenci isterse yeniden başvurabilir. */
    public void delete(User actor, String clubId, String applicationId) {
        access.requireClubOwner(actor, clubId);
        ClubApplication application = applications.findById(applicationId)
                .filter(a -> clubId.equals(a.clubId()))   // başka kulübün başvurusu bu yoldan silinemez
                .orElseThrow(() -> ApiException.notFound(ErrorMessages.APPLICATION_NOT_FOUND));
        applications.deleteById(application.id());
    }

    public List<ClubApplication> list(User actor, String clubId) {
        access.requireClubOwner(actor, clubId);
        return applications.findByClubIdOrderBySubmittedAtDesc(clubId);
    }
}
