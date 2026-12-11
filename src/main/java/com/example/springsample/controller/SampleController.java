package com.example.springsample.controller;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.LocalDateTime;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/samples")
public class SampleController {

    /** GET /api/samples/hello?name=World */
    @GetMapping("/hello")
    public SampleResponse hello(@RequestParam(defaultValue = "World") String name) {
        return new SampleResponse("Hello, " + name + "!", LocalDateTime.now());
    }

    /** POST /api/samples/echo  {"message": "..."} */
    @PostMapping("/echo")
    @ResponseStatus(HttpStatus.CREATED)
    public SampleResponse echo(@Valid @RequestBody SampleRequest request) {
        return new SampleResponse(request.message(), LocalDateTime.now());
    }

    public record SampleRequest(
            @NotBlank @Size(max = 100) String message) {
    }

    public record SampleResponse(String message, LocalDateTime timestamp) {
    }
}
