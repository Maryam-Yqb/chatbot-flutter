#ifndef GEMINI_API_H
#define GEMINI_API_H

#include <string>
#include <curl/curl.h>
#include <iostream>
#include <sstream>
#include "config.h"

class GeminiAPI {
private:
    static size_t WriteCallback(void* contents, size_t size, size_t nmemb, void* userp) {
        ((std::string*)userp)->append((char*)contents, size * nmemb);
        return size * nmemb;
    }

public:
    // Gemini API se response generate karo
    static std::string generateResponse(const std::string& userInput) {
        CURL* curl;
        CURLcode res;
        std::string readBuffer;

        curl = curl_easy_init();
        if (curl) {
            // API URL
            std::string url = "https://generativelanguage.googleapis.com/v1beta/models/";
            url += GEMINI_MODEL;
            url += ":generateContent?key=" + GEMINI_API_KEY;

            // JSON payload
            std::stringstream jsonPayload;
            jsonPayload << "{";
            jsonPayload << "\"contents\": [{";
            jsonPayload << "\"parts\": [{";
            jsonPayload << "\"text\": \"" << escapeJson(userInput) << "\"";
            jsonPayload << "}]";
            jsonPayload << "}]";
            jsonPayload << "}";

            std::string payload = jsonPayload.str();

            std::cout << "[Calling Gemini AI...]" << std::endl;

            curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
            curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload.c_str());
            curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
            curl_easy_setopt(curl, CURLOPT_WRITEDATA, &readBuffer);
            curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER, 0L);
            curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);

            struct curl_slist* headers = NULL;
            headers = curl_slist_append(headers, "Content-Type: application/json");
            curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);

            res = curl_easy_perform(curl);

            if (res != CURLE_OK) {
                std::cerr << "[Gemini Error]: " << curl_easy_strerror(res) << std::endl;
                curl_easy_cleanup(curl);
                curl_slist_free_all(headers);
                return "Sorry, I couldn't connect to Gemini AI. Please try again.";
            }

            curl_easy_cleanup(curl);
            curl_slist_free_all(headers);
        }

        // Parse response
        return parseGeminiResponse(readBuffer);
    }

private:
    // Escape special characters for JSON
    static std::string escapeJson(const std::string& str) {
        std::string escaped;
        for (char c : str) {
            switch (c) {
                case '"':  escaped += "\\\""; break;
                case '\\': escaped += "\\\\"; break;
                case '\b': escaped += "\\b"; break;
                case '\f': escaped += "\\f"; break;
                case '\n': escaped += "\\n"; break;
                case '\r': escaped += "\\r"; break;
                case '\t': escaped += "\\t"; break;
                default:   escaped += c; break;
            }
        }
        return escaped;
    }

    // Parse Gemini JSON response
    static std::string parseGeminiResponse(const std::string& jsonResponse) {
        if (jsonResponse.empty()) {
            return "Empty response from Gemini.";
        }

        // Find "text" field in response
        size_t textPos = jsonResponse.find("\"text\":");
        if (textPos == std::string::npos) {
            std::cerr << "[Debug] Response: " << jsonResponse << std::endl;
            return "Could not parse Gemini response.";
        }

        // Extract text content
        textPos += 8; // Skip "text":"
        size_t startQuote = jsonResponse.find("\"", textPos);
        if (startQuote == std::string::npos) return "Parse error.";

        size_t endQuote = jsonResponse.find("\"", startQuote + 1);
        if (endQuote == std::string::npos) return "Parse error.";

        std::string response = jsonResponse.substr(startQuote + 1, endQuote - startQuote - 1);

        // Unescape JSON characters
        return unescapeJson(response);
    }

    // Unescape JSON characters
    static std::string unescapeJson(const std::string& str) {
        std::string unescaped;
        for (size_t i = 0; i < str.length(); ++i) {
            if (str[i] == '\\' && i + 1 < str.length()) {
                switch (str[i + 1]) {
                    case 'n': unescaped += '\n'; i++; break;
                    case 't': unescaped += '\t'; i++; break;
                    case 'r': unescaped += '\r'; i++; break;
                    case '\\': unescaped += '\\'; i++; break;
                    case '"': unescaped += '"'; i++; break;
                    default: unescaped += str[i]; break;
                }
            } else {
                unescaped += str[i];
            }
        }
        return unescaped;
    }
};

#endif