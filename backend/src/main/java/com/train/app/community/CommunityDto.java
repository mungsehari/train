package com.train.app.community;

import java.util.Map;

/** reports: how many reports of each type in the last few hours. rating: average stars, null if none yet. */
public record CommunityDto(Map<String, Long> reports, Double ratingAverage, long ratingCount, int reportWindowHours) {
}
