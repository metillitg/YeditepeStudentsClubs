package com.yeditepe.clubs.domain;

import java.util.List;

/** Kulübün kaydolma formu: bağlantı ({@code LINK}) ya da uygulama içi sorular ({@code BUILT_IN}). */
public record JoinForm(JoinFormMode mode, String linkUrl, List<JoinFormField> fields) {

    public static JoinForm none() { return new JoinForm(JoinFormMode.NONE, "", List.of()); }
}
