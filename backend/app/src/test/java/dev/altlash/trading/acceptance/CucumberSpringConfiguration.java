package dev.altlash.trading.acceptance;

import dev.altlash.trading.TestcontainersConfiguration;
import dev.altlash.trading.TradingApplication;
import io.cucumber.spring.CucumberContextConfiguration;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.context.annotation.Import;

@CucumberContextConfiguration
@SpringBootTest(classes = TradingApplication.class, webEnvironment = WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
public class CucumberSpringConfiguration {}
