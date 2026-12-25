package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.UpdateClubRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.ClubRepository;
import com.yeditepe.clubs.util.Texts;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Locale;

@Service
public class ClubService {
    private final ClubRepository clubs;
    private final AccessPolicy access;
    private final JoinFormNormalizer joinForms;

    public ClubService(ClubRepository clubs, AccessPolicy access, JoinFormNormalizer joinForms) {
        this.clubs = clubs;
        this.access = access;
        this.joinForms = joinForms;
    }

    public List<Club> list() {
        return clubs.findAllByOrderByNameAsc();
    }

    public Club require(String id) {
        return clubs.findById(id).orElseThrow(() -> ApiException.notFound(ErrorMessages.CLUB_NOT_FOUND));
    }

    /** Kulüp sayfasını (açıklama, iletişim, kaydolma formu) yalnızca o kulübün hesabı güncelleyebilir. */
    public Club update(User actor, String clubId, UpdateClubRequest request) {
        access.requireClubOwner(actor, clubId);
        require(clubId);

        String instagram = Texts.strip(request.instagram()).replaceAll("^@+", "");
        Club updated = new Club(clubId,
                Texts.strip(request.name()),
                request.kind(),
                Texts.strip(request.category()),
                Texts.strip(request.tagline()),
                Texts.strip(request.about()),
                request.colorHex().toUpperCase(Locale.ROOT),
                request.symbol(),
                instagram,
                Texts.strip(request.contactEmail()),
                joinForms.normalize(request.joinForm()));
        return clubs.save(updated);
    }
}
