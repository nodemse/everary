import 'models.dart';

String _e(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// HTML de départ d'un nouveau document, avec les vraies classes de la publication (rendues par collector.css).
String documentTemplate(DocKind kind, {String title = 'Titre du document', String publicationTitle = 'Titre de la publication'}) {
  final t = _e(title);
  switch (kind) {
    case DocKind.cover:
      return '<header>\n<h1 class="coverTtl"><strong>${_e(publicationTitle.toUpperCase())}</strong></h1>\n</header>';
    case DocKind.titlePage:
      return '<header>\n<p class="contextTtl"><strong>Page de titre</strong></p>\n<h1><strong>${_e(publicationTitle)}</strong></h1>\n</header>\n'
          '<div class="bodyTxt">\n<p class="si">Texte de la page des éditeurs.</p>\n</div>';
    case DocKind.contents:
      return '<header>\n<h1><strong>$t</strong></h1>\n</header>\n<div class="bodyTxt">\n<p>Sommaire…</p>\n</div>';
    case DocKind.studyArticle:
      return '<header>\n<div class="dc-bleedToArticleEdge dc-paddingToContentEdge du-bgColor--coral-500 du-padding-vertical--2">'
          '<p class="contextTtl du-color--white"><strong>SEMAINE DU … AU …</strong></p></div>\n'
          '<h1 class="du-color--coolGray-700 du-margin-top--8"><strong>$t</strong></h1>\n</header>\n'
          '<div class="du-color--textSubdued du-margin-vertical--8"><p class="themeScrp"><em>« Texte thème »</em> (Jean 17:17).</p></div>\n'
          '<div class="bodyTxt">\n'
          '<p class="qu"><strong>1.</strong> Première question d’étude ?</p>\n'
          '<p><span class="parNum"></span>Premier paragraphe d’étude.</p>\n'
          '</div>';
    case DocKind.feature:
    case DocKind.article:
      return '<header>\n<p class="contextTtl"><strong>SUR-TITRE</strong></p>\n<h1><strong>$t</strong></h1>\n</header>\n'
          '<div class="bodyTxt">\n<p>Écrivez votre texte ici.</p>\n</div>';
  }
}
