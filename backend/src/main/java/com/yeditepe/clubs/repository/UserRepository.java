package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.User;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.Optional;

public interface UserRepository extends MongoRepository<User, String> {
    Optional<User> findByStudentNumber(String studentNumber);
}
