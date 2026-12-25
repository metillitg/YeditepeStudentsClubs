package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.Club;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface ClubRepository extends MongoRepository<Club, String> {
    List<Club> findAllByOrderByNameAsc();
}
