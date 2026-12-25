package com.yeditepe.clubs.dto.response;

import java.util.Collection;
import java.util.List;
import java.util.function.Function;

/**
 * Tüm API yanıtlarının ortak tipi. Java record'ları bir sınıftan türeyemediği için base bir arayüzdür;
 * her yanıt kaydı {@code record ... implements BaseResponse} olarak bunu uygular.
 * <p>
 * Yanıt gövdesi sarmalanmaz (iOS tarafı doğrudan {@code Club}, {@code ClubEvent} vb. bekler), yani JSON
 * şekli değişmez. Arayüz, tüm yanıtların kullandığı ortak yardımcıları tek yerde toplar:
 * <ul>
 *   <li>{@link #orEmpty(String)} — iOS'taki {@code String} alanları null kabul etmez, boş metne çevrilir.</li>
 *   <li>{@link #mapAll(Collection, Function)} — entity listesini yanıt listesine çevirir (controller'larda tekrar etmesin).</li>
 * </ul>
 */
public interface BaseResponse {

    /** {@code null} → {@code ""}. */
    static String orEmpty(String s) {
        return s == null ? "" : s;
    }

    /** {@code BaseResponse.mapAll(clubs, ClubResponse::from)} */
    static <E, R extends BaseResponse> List<R> mapAll(Collection<E> source, Function<? super E, R> mapper) {
        return source.stream().<R>map(mapper).toList();
    }
}
