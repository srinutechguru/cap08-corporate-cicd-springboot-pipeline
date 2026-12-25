package com.srinutechguru.cap08.controller;

import com.srinutechguru.cap08.model.Item;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.atomic.AtomicLong;

@RestController
@RequestMapping("/api")
public class CatalogController {

    private final AtomicLong idGen = new AtomicLong(3);
    private final List<Item> items = new CopyOnWriteArrayList<>(List.of(
        new Item(1L, "Splendor", "Strategy", 5),
        new Item(2L, "Clue", "Mystery", 4),
        new Item(3L, "Catan", "Strategy", 5)
    ));

    @Value("${app.env:dev}")
    private String appEnv;

    @Value("${app.version:v1.0.0}")
    private String appVersion;

    @GetMapping("/status")
    public Map<String, Object> status() {
        return Map.of(
            "brand", "SrinuTechGuru",
            "service", "cap08-corporate-cicd",
            "environment", appEnv,
            "version", appVersion,
            "status", "UP"
        );
    }

    @GetMapping("/items")
    public List<Item> listItems() {
        return items;
    }

    @PostMapping("/items")
    public ResponseEntity<Item> addItem(@RequestBody Item request) {
        Item created = new Item(idGen.incrementAndGet(), request.name(), request.category(), request.rating());
        items.add(created);
        return ResponseEntity.status(201).body(created);
    }
}
