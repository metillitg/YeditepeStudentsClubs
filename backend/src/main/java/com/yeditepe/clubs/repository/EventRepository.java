package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.Event;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface EventRepository extends MongoRepository<Event, String> {
    List<Event> findAllByOrderByStartDateAsc();

    List<Event> findByClubId(String clubId);
}
