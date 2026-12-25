package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.Rsvp;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.Collection;
import java.util.List;

public interface RsvpRepository extends MongoRepository<Rsvp, String> {
    List<Rsvp> findByUserId(String userId);

    long countByEventId(String eventId);

    boolean existsByUserIdAndEventId(String userId, String eventId);

    void deleteByUserIdAndEventId(String userId, String eventId);

    List<Rsvp> findByEventIdIn(Collection<String> eventIds);

    void deleteByEventId(String eventId);

    void deleteByUserId(String userId);
}
