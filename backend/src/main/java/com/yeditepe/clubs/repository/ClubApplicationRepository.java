package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.ClubApplication;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;
import java.util.Optional;

public interface ClubApplicationRepository extends MongoRepository<ClubApplication, String> {
    List<ClubApplication> findByClubIdOrderBySubmittedAtDesc(String clubId);

    Optional<ClubApplication> findByClubIdAndUserId(String clubId, String userId);

    List<ClubApplication> findByUserId(String userId);

    void deleteByUserId(String userId);
}
