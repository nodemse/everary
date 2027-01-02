// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'localization.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get search_hint => 'Pesquisar...';

  @override
  String get action_about => 'Sobre';

  @override
  String get action_accept => 'Aceitar';

  @override
  String get action_accept_uppercase => 'ACEITAR';

  @override
  String get action_add => 'Adicionar';

  @override
  String get action_add_a_note => 'Adicionar uma nota';

  @override
  String get action_add_a_tag => 'Adicionar uma etiqueta';

  @override
  String get action_add_from_camera => 'Adicionar a partir da câmera';

  @override
  String get action_add_from_files => 'Adicionar a partir do arquivo';

  @override
  String get action_add_from_photos => 'Adicionar a partir da galeria';

  @override
  String get action_add_playlist => 'Adicionar uma playlist';

  @override
  String get action_add_to_playlist => 'Adicionar à playlist';

  @override
  String get action_add_to_playlist_uppercase => 'ADICIONAR À PLAYLIST';

  @override
  String get action_add_uppercase => 'ADICIONAR';

  @override
  String get action_allow => 'Permitir';

  @override
  String get action_ask_me_again_later => 'Perguntar depois';

  @override
  String get action_ask_me_again_later_uppercase => 'PERGUNTAR DEPOIS';

  @override
  String get action_back => 'Voltar';

  @override
  String get action_backup_and_restore => 'Backup e restauração';

  @override
  String get action_backup_create => 'Fazer backup';

  @override
  String get action_bookmark => 'Marcador';

  @override
  String get action_bookmark_replace => 'Substituir marcador';

  @override
  String get action_bookmark_uppercase => 'MARCADOR';

  @override
  String get action_bookmarks => 'Marcadores';

  @override
  String get action_books => 'Livros';

  @override
  String get action_cancel => 'Cancelar';

  @override
  String get action_cancel_uppercase => 'CANCELAR';

  @override
  String get action_change_color => 'Mudar cor';

  @override
  String get action_chapters => 'Capítulos';

  @override
  String get action_chapters_uppercase => 'CAPÍTULOS';

  @override
  String get action_chronometer => 'Cronómetro';

  @override
  String get action_check => 'Verificar';

  @override
  String get action_clear => 'Limpar';

  @override
  String get action_clear_cache => 'Limpar cache';

  @override
  String get action_clear_selection => 'Limpar seleção';

  @override
  String get action_close => 'Fechar';

  @override
  String get action_close_upper => 'FECHAR';

  @override
  String get action_collapse => 'Recolher';

  @override
  String get action_contents => 'Sumário';

  @override
  String get action_continue => 'Continuar';

  @override
  String get action_continue_uppercase => 'CONTINUAR';

  @override
  String get action_copy => 'Copiar';

  @override
  String get action_copy_uppercase => 'COPIAR';

  @override
  String get action_copy_lyrics => 'Copiar letra';

  @override
  String get action_copy_subtitles => 'Copiar legendas';

  @override
  String get action_create => 'Criar';

  @override
  String get action_create_a_playlist => 'Criar uma playlist';

  @override
  String get action_create_a_playlist_uppercase => 'CRIAR UMA PLAYLIST';

  @override
  String get action_customize => 'Personalizar';

  @override
  String get action_customize_uppercase => 'PERSONALIZAR';

  @override
  String get action_decline => 'Rejeitar';

  @override
  String get action_decline_uppercase => 'REJEITAR';

  @override
  String get action_define => 'Definir';

  @override
  String get action_define_uppercase => 'DEFINIR';

  @override
  String get action_delete => 'Excluir';

  @override
  String get action_delete_all => 'Excluir todos';

  @override
  String get action_delete_all_media => 'Todas as mídias';

  @override
  String get action_delete_all_media_uppercase => 'TODAS AS MÍDIAS';

  @override
  String get action_delete_audio => 'Excluir áudio';

  @override
  String action_delete_item(Object name) {
    return 'Excluir \"$name\"';
  }

  @override
  String get action_delete_media_from_this_publication =>
      'Mídias desta publicação';

  @override
  String get action_delete_media_from_this_publication_uppercase =>
      'MÍDIAS DESTA PUBLICAÇÃO';

  @override
  String get action_delete_note => 'Excluir nota';

  @override
  String get action_delete_publication => 'Excluir publicação';

  @override
  String get action_delete_publication_media => 'Excluir publicação e mídias';

  @override
  String get action_delete_publication_media_uppercase =>
      'EXCLUIR PUBLICAÇÃO E MÍDIAS';

  @override
  String get action_delete_publication_only => 'Excluir somente a publicação';

  @override
  String get action_delete_publication_only_uppercase =>
      'EXCLUIR SOMENTE A PUBLICAÇÃO';

  @override
  String action_delete_publications(Object count) {
    return 'Excluir $count itens';
  }

  @override
  String get action_delete_uppercase => 'EXCLUIR';

  @override
  String get action_deselect_all => 'Desmarcar todos';

  @override
  String get action_discard => 'Rejeitar';

  @override
  String get action_display_furigana => 'Mostrar furigana';

  @override
  String get action_display_pinyin => 'Mostrar pinyin';

  @override
  String get action_display_menu => 'Mostrar menu';

  @override
  String get action_display_yale => 'Mostrar romanização de Yale';

  @override
  String get action_do_not_show_again => 'Não mostrar novamente';

  @override
  String get action_done => 'Concluído';

  @override
  String get action_done_uppercase => 'CONCLUÍDO';

  @override
  String get action_download => 'Baixar';

  @override
  String get action_download_all => 'Baixar todos';

  @override
  String get action_download_all_uppercase => 'BAIXAR TODOS';

  @override
  String get action_download_audio => 'Baixar áudio';

  @override
  String action_download_audio_size(Object size) {
    return 'Baixar áudio ($size)';
  }

  @override
  String get action_download_bible => 'Baixar uma Bíblia';

  @override
  String get action_download_media => 'Baixar mídias';

  @override
  String action_download_publication(Object title) {
    return 'Baixar $title';
  }

  @override
  String get action_download_supplemental_videos => 'Baixar vídeos adicionais';

  @override
  String get action_download_uppercase => 'BAIXAR';

  @override
  String action_download_video(Object option, Object size) {
    return 'Baixar $option ($size)';
  }

  @override
  String get action_download_videos => 'Baixar vídeos';

  @override
  String get action_duplicate => 'Duplicar';

  @override
  String get action_edit => 'Editar';

  @override
  String get action_edit_uppercase => 'EDITAR';

  @override
  String get action_enter => 'Enviar';

  @override
  String get action_enter_uppercase => 'ENVIAR';

  @override
  String get action_expand => 'Expandir';

  @override
  String get action_export => 'Exportar';

  @override
  String get action_favorites_add => 'Adicionar aos Favoritos';

  @override
  String get action_favorites_remove => 'Excluir dos Favoritos';

  @override
  String get action_full_screen => 'Tela inteira';

  @override
  String get action_full_screen_exit => 'Sair da tela cheia';

  @override
  String get action_keep_system_bars => 'Conserver les barres système';

  @override
  String get action_go_to_playlist => 'Ir para a playlist';

  @override
  String get action_go_to_publication => 'Ir para a publicação';

  @override
  String get action_got_it => 'Entendi';

  @override
  String get action_got_it_uppercase => 'ENTENDI';

  @override
  String get action_hide => 'Ocultar';

  @override
  String get action_highlight => 'Destacar';

  @override
  String get action_history => 'Histórico';

  @override
  String get action_import_anyway => 'Importar mesmo assim';

  @override
  String get action_import_file => 'Importar arquivo';

  @override
  String get action_import_publication => 'Importar uma publicação';

  @override
  String get action_import_playlist => 'Importar uma playlist';

  @override
  String get action_just_once => 'Só uma vez';

  @override
  String get action_just_once_uppercase => 'SÓ UMA VEZ';

  @override
  String get action_keep_editing => 'Continuar editando';

  @override
  String get action_languages => 'Idiomas';

  @override
  String get action_later => 'Baixar depois';

  @override
  String get action_learn_more => 'Saiba mais';

  @override
  String get action_make_available_offline => 'Tornar disponível off-line';

  @override
  String get action_media_minimize => 'Minimizar';

  @override
  String get action_media_restore => 'Maximizar';

  @override
  String get action_more_songs => 'Mais músicas';

  @override
  String get action_navigation_menu_close => 'Fechar o menu de navegação';

  @override
  String get action_navigation_menu_open => 'Abrir o menu de navegação';

  @override
  String get action_new_note_in_this_tag => 'Adicionar nota nesta etiqueta';

  @override
  String get action_new_tag => 'Nova etiqueta';

  @override
  String get action_next => 'Próximo';

  @override
  String get action_no => 'Não';

  @override
  String get action_note_minimize => 'Minimizar nota';

  @override
  String get action_note_restore => 'Restaurar nota';

  @override
  String get action_ok => 'OK';

  @override
  String get action_open => 'Abrir';

  @override
  String get action_open_in => 'Abrir em...';

  @override
  String get action_open_in_jworg => 'Abrir no JW.ORG';

  @override
  String get action_open_in_online_library => 'Abrir na Biblioteca On-line';

  @override
  String get action_open_in_share => 'Compartilhar link';

  @override
  String get action_open_in_share_file => 'Compartilhar arquivo';

  @override
  String get action_open_uppercase => 'ABRIR';

  @override
  String get action_outline_of_contents => 'Conteúdo do livro';

  @override
  String get action_outline_of_contents_uppercase => 'CONTEÚDO DO LIVRO';

  @override
  String get action_pause => 'Pausar';

  @override
  String get action_personal_data_backup => 'Fazer backup';

  @override
  String get action_personal_data_backup_internal =>
      'Backup de uma atualização recente';

  @override
  String get action_personal_data_backup_internal_uppercase =>
      'BACKUP DE UMA ATUALIZAÇÃO RECENTE';

  @override
  String get action_personal_data_backup_uppercase => 'FAZER BACKUP';

  @override
  String get action_personal_data_backup_what_i_have_now =>
      'Backup do que está no aparelho';

  @override
  String get action_personal_data_backup_what_i_have_now_uppercase =>
      'BACKUP DO QUE ESTÁ NO APARELHO';

  @override
  String get action_personal_data_delete_backup => 'Excluir backup';

  @override
  String get action_personal_data_delete_backup_uppercase => 'EXCLUIR BACKUP';

  @override
  String get action_personal_data_do_not_backup => 'Não fazer backup';

  @override
  String get action_personal_data_do_not_backup_uppercase => 'NÃO FAZER BACKUP';

  @override
  String get action_personal_data_keep_current =>
      'Manter o que está no aparelho';

  @override
  String get action_personal_data_keep_current_uppercase =>
      'MANTER O QUE ESTÁ NO APARELHO';

  @override
  String get action_personal_data_restore_internal_backup =>
      'Restaurar o backup';

  @override
  String get action_personal_data_restore_internal_backup_uppercase =>
      'RESTAURAR O BACKUP';

  @override
  String get action_play => 'Reproduzir';

  @override
  String get action_play_all => 'Reproduzir todos';

  @override
  String get action_play_audio => 'Reproduzir áudio';

  @override
  String get action_play_downloaded => 'Reproduzir os arquivos baixados';

  @override
  String get action_play_this_track_only => 'Reproduzir apenas esse arquivo';

  @override
  String get action_playlist_end_continue => 'Continuar';

  @override
  String get action_playlist_end_freeze => 'Pausar';

  @override
  String get action_playlist_end_stop => 'Parar';

  @override
  String get action_previous => 'Anterior';

  @override
  String get action_reading_mode => 'Modo leitura';

  @override
  String get action_hide_highlights => 'Ocultar realces';

  @override
  String get action_refresh => 'Atualizar';

  @override
  String get action_refresh_uppercase => 'ATUALIZAR';

  @override
  String get action_remove => 'Excluir';

  @override
  String action_remove_audio_size(Object size) {
    return 'Excluir áudio ($size)';
  }

  @override
  String get action_remove_from_device => 'Excluir do dispositivo';

  @override
  String get action_remove_supplemental_videos => 'Excluir vídeos adicionais';

  @override
  String get action_remove_tag => 'Remover etiqueta';

  @override
  String get action_remove_uppercase => 'REMOVER';

  @override
  String action_remove_video_size(Object size) {
    return 'Excluir vídeo ($size)';
  }

  @override
  String get action_remove_videos => 'Excluir vídeos';

  @override
  String get action_rename => 'Renomear';

  @override
  String get action_rename_uppercase => 'RENOMEAR';

  @override
  String get action_reopen_second_window => 'Abrir novamente';

  @override
  String get action_replace => 'Substituir';

  @override
  String get action_reset => 'Redefinir';

  @override
  String get action_reset_uppercase => 'REDEFINIR';

  @override
  String get action_reset_today_uppercase => 'HOJE';

  @override
  String get action_restore => 'Restaurar';

  @override
  String get action_restore_a_backup => 'Restaurar backup';

  @override
  String get action_restore_uppercase => 'RESTAURAR';

  @override
  String get action_retry => 'Tentar de novo';

  @override
  String get action_retry_uppercase => 'TENTAR DE NOVO';

  @override
  String get action_save_image => 'Salvar imagem';

  @override
  String get action_search => 'Buscar';

  @override
  String get action_search_uppercase => 'BUSCAR';

  @override
  String get action_see_all => 'Ver todos';

  @override
  String get action_select => 'Selecionar';

  @override
  String get action_select_all => 'Marcar todos';

  @override
  String get action_settings => 'Configurações';

  @override
  String get action_settings_uppercase => 'CONFIGURAÇÕES';

  @override
  String get action_share => 'Compartilhar';

  @override
  String get action_share_uppercase => 'COMPARTILHAR';

  @override
  String get action_share_image => 'Compartilhar imagem';

  @override
  String get action_shuffle => 'Modo aleatório';

  @override
  String get action_show_lyrics => 'Ver letra';

  @override
  String get action_show_subtitles => 'Ver legendas';

  @override
  String get action_sort_by => 'Organizar por';

  @override
  String get action_stop_download => 'Interromper download';

  @override
  String get action_stop_trying => 'Interromper';

  @override
  String get action_stop_trying_uppercase => 'INTERROMPER';

  @override
  String get action_stream => 'Exibição';

  @override
  String get action_text_settings => 'Configurações de texto';

  @override
  String get action_translations => 'Versões';

  @override
  String get action_trim => 'Editar';

  @override
  String get action_try_again => 'Tentar de novo';

  @override
  String get action_try_again_uppercase => 'TENTAR DE NOVO';

  @override
  String get action_ungroup => 'Dividir';

  @override
  String get action_update => 'Atualizar';

  @override
  String get action_update_all => 'Atualizar tudo';

  @override
  String action_update_audio_size(Object size) {
    return 'Atualizar áudio ($size)';
  }

  @override
  String action_update_video_size(Object size) {
    return 'Atualizar vídeo ($size)';
  }

  @override
  String get action_view_mode_image => 'Versão impressa';

  @override
  String get action_view_mode_text => 'Versão digital';

  @override
  String get action_view_picture => 'Visualizar imagem';

  @override
  String get action_view_source => 'Ver fonte';

  @override
  String get action_view_text => 'Versão em texto';

  @override
  String get action_volume_adjust => 'Ajustar volume';

  @override
  String get action_volume_mute => 'Desativar áudio';

  @override
  String get action_volume_unmute => 'Ativar áudio';

  @override
  String get action_yes => 'Sim';

  @override
  String get label_additional_reading => 'Leia também';

  @override
  String label_all_notes(Object count) {
    return 'Todas as $count notas';
  }

  @override
  String label_all_tags(Object count) {
    return 'Todas as $count etiquetas';
  }

  @override
  String get label_all_types => 'Todas as categorias';

  @override
  String get label_audio_available => 'Áudio disponível';

  @override
  String get label_breaking_news => 'Últimas notícias';

  @override
  String label_breaking_news_count(Object count, Object total) {
    return '$count de $total';
  }

  @override
  String get label_color_blue => 'Azul';

  @override
  String get label_color_green => 'Verde';

  @override
  String get label_color_orange => 'Laranja';

  @override
  String get label_color_pink => 'Rosa';

  @override
  String get label_color_purple => 'Roxo';

  @override
  String get label_color_yellow => 'Amarelo';

  @override
  String label_convention_day(Object number) {
    return 'Dia $number';
  }

  @override
  String get label_convention_releases => 'Lançamentos do Congresso';

  @override
  String label_date_range_one_month(Object day1, Object day2, Object month) {
    return '$day1-$day2 de $month';
  }

  @override
  String label_date_range_two_months(
    Object day1,
    Object day2,
    Object month1,
    Object month2,
  ) {
    return '$day1 de $month1-$day2 de $month2';
  }

  @override
  String label_document_pub_title(Object doc, Object pub) {
    return '$doc - $pub';
  }

  @override
  String get label_download_all_cloud_uppercase => 'NA NUVEM';

  @override
  String get label_download_all_device_uppercase => 'NO SEU DISPOSITIVO';

  @override
  String label_download_all_files(Object count) {
    return '$count arquivos';
  }

  @override
  String get label_download_all_one_file => '1 arquivo';

  @override
  String get label_download_all_up_to_date => 'Você já baixou todos';

  @override
  String get label_download_video => 'Baixar vídeo';

  @override
  String get label_downloaded => 'Baixados';

  @override
  String get label_downloaded_uppercase => 'BAIXADOS';

  @override
  String label_duration(Object time) {
    return 'Duração $time';
  }

  @override
  String get label_entire_video => 'Vídeo completo';

  @override
  String get label_home_frequently_used => 'Mais usados';

  @override
  String get label_icon_bookmark => 'Marcador';

  @override
  String get label_icon_bookmark_actions => 'Opções do marcador';

  @override
  String get label_icon_bookmark_delete => 'Excluir marcador';

  @override
  String get label_icon_download_publication => 'Baixar publicação';

  @override
  String get label_icon_extracted_content => 'Referências';

  @override
  String get label_icon_footnotes => 'Notas de rodapé';

  @override
  String get label_icon_marginal_references => 'Referências marginais';

  @override
  String get label_icon_parallel_translations => 'Comparar versões';

  @override
  String get label_icon_scroll_down => 'Rolar para baixo';

  @override
  String get label_icon_search_suggestion => 'Sugestão de busca';

  @override
  String get label_icon_supplementary_hide => 'Esconder painel';

  @override
  String get label_icon_supplementary_show => 'Mostrar painel';

  @override
  String get label_import => 'Importar';

  @override
  String get label_import_jwpub => 'Importar JWPUB';

  @override
  String get label_import_playlists => 'Importar playlists';

  @override
  String get label_import_uppercase => 'IMPORTAR';

  @override
  String label_languages_2(Object language1, Object language2) {
    return '$language1 e $language2';
  }

  @override
  String label_languages_3_or_more(Object count, Object language) {
    return '$language e $count mais';
  }

  @override
  String get label_languages_more => 'Outros idiomas';

  @override
  String get label_languages_more_uppercase => 'OUTROS IDIOMAS';

  @override
  String get label_languages_recommended => 'Recomendadas';

  @override
  String get label_languages_recommended_uppercase => 'RECOMENDADAS';

  @override
  String label_last_updated(Object datetime) {
    return 'Última atualização realizada em $datetime';
  }

  @override
  String get label_marginal_general => 'Geral';

  @override
  String get label_marginal_parallel_account => 'Relato paralelo';

  @override
  String get label_marginal_quotation => 'Citação';

  @override
  String get label_markers => 'Marcadores';

  @override
  String get label_media_gallery => 'Mídias';

  @override
  String get label_memorial => 'Comemoração';

  @override
  String get label_more => 'Mais';

  @override
  String get label_not_included => 'Não incluídas';

  @override
  String get label_not_included_uppercase => 'NÃO INCLUÍDAS';

  @override
  String get label_note => 'Nota';

  @override
  String get label_note_title => 'Título';

  @override
  String get label_notes => 'Notas';

  @override
  String get label_notes_uppercase => 'NOTAS';

  @override
  String get label_off => 'Desligado';

  @override
  String get label_on => 'Ativado';

  @override
  String get label_other_articles => 'Outros artigos desta revista';

  @override
  String get label_other_meeting_publications =>
      'Outras publicações usadas nas reuniões';

  @override
  String get label_overview => 'Visão geral';

  @override
  String get label_paused => 'Pausar';

  @override
  String get label_pending_updates => 'Atualizações pendentes';

  @override
  String get label_pending_updates_uppercase => 'ATUALIZAÇÕES PENDENTES';

  @override
  String get label_picture => 'Imagem';

  @override
  String get label_pictures => 'Imagens';

  @override
  String get label_pictures_videos_uppercase => 'IMAGENS E VÍDEOS';

  @override
  String get label_playback_position => 'Ponto da reprodução';

  @override
  String get label_playback_speed => 'Velocidade';

  @override
  String label_playback_speed_colon(Object speed) {
    return 'Velocidade: $speed';
  }

  @override
  String label_playback_speed_normal(Object speed) {
    return '$speed · Normal';
  }

  @override
  String get label_playing => 'Reproduzir';

  @override
  String get label_playing_pip => 'Reproduzindo em picture-in-picture';

  @override
  String label_playlist_duration(Object number) {
    return '$number minutos';
  }

  @override
  String label_playlist_items(Object count) {
    return '$count itens';
  }

  @override
  String label_playlist_midweek_meeting(Object date) {
    return 'Vida e Ministério · $date';
  }

  @override
  String get label_playlist_name => 'Nome da playlist';

  @override
  String label_playlist_watchtower_study(Object date) {
    return 'Estudo de A Sentinela · $date';
  }

  @override
  String get label_playlist_when_done => 'Após esse item...';

  @override
  String get label_reference_works => 'Obras de referência';

  @override
  String get label_related_scriptures => 'Texto(s) relacionado(s):';

  @override
  String get label_repeat => 'Repetir';

  @override
  String get label_repeat_all => 'Repetir todos';

  @override
  String get label_repeat_all_short => 'Todos';

  @override
  String get label_repeat_off => 'Não repetir';

  @override
  String get label_repeat_one => 'Repetir um';

  @override
  String get label_repeat_one_short => 'Um';

  @override
  String get label_research_guide => 'Guia de Pesquisa';

  @override
  String get label_search_jworg => 'Buscar no JW.ORG';

  @override
  String get label_search_playlists => 'Buscar playlists';

  @override
  String get label_seek_back_5 => 'Voltar 5 segundos';

  @override
  String get label_seek_forward_15 => 'Avançar 15 segundos';

  @override
  String get label_select_a_week => 'Escolha uma semana';

  @override
  String get label_select_markers => 'Selecionar marcadores';

  @override
  String get label_settings => 'Configurações';

  @override
  String get label_settings_airplay => 'AirPlay';

  @override
  String get label_settings_airplay_disconnect => 'Desconectar AirPlay';

  @override
  String get label_settings_cast => 'Transmitir';

  @override
  String get label_settings_cast_disconnect => 'Parar de transmitir';

  @override
  String label_share_start_at(Object marker) {
    return 'Iniciar em $marker';
  }

  @override
  String get label_shuffle_off => 'Não aleatório';

  @override
  String get label_shuffle_on => 'Aleatório';

  @override
  String get label_sort_frequently_used => 'Mais usados';

  @override
  String get label_sort_largest_size => 'Maior arquivo';

  @override
  String get label_sort_publication_symbol => 'Símbolo da publicação';

  @override
  String get label_sort_rarely_used => 'Menos usados';

  @override
  String get label_sort_title => 'Título';

  @override
  String get label_sort_year => 'Ano';

  @override
  String label_streaming_media(Object title) {
    return 'Em exibição · $title';
  }

  @override
  String get label_study_bible_content_available =>
      'Conteúdo da Bíblia de Estudo disponível';

  @override
  String get label_study_content => 'Conteúdo de estudo';

  @override
  String get label_supplemental_videos => 'Vídeos adicionais';

  @override
  String get label_support_code => 'Código';

  @override
  String get label_support_code_uppercase => 'CÓDIGO';

  @override
  String get label_tags => 'Etiquetas';

  @override
  String get label_tags_uppercase => 'ETIQUETAS';

  @override
  String get label_text_size_slider => 'Ajustar tamanho do texto';

  @override
  String get label_thumbnail_publication => 'Miniatura da publicação';

  @override
  String get label_topics_publications_media =>
      'Assuntos, publicações e mídias';

  @override
  String label_trim_current(Object timecode) {
    return 'Reproduzindo em $timecode';
  }

  @override
  String label_trim_end(Object timecode) {
    return 'Terminando em $timecode';
  }

  @override
  String label_trim_start(Object timecode) {
    return 'Começando em $timecode';
  }

  @override
  String label_units_storage_bytes(Object number) {
    return '$number bytes';
  }

  @override
  String label_units_storage_gb(Object number) {
    return '$number GB';
  }

  @override
  String label_units_storage_kb(Object number) {
    return '$number KB';
  }

  @override
  String label_units_storage_mb(Object number) {
    return '$number MB';
  }

  @override
  String label_units_storage_tb(Object number) {
    return '$number TB';
  }

  @override
  String get label_untagged => 'Sem etiqueta';

  @override
  String get label_unused_bookmark => 'Marcador não usado';

  @override
  String get label_update_available => 'Atualização disponível';

  @override
  String get label_videos => 'Vídeos';

  @override
  String get label_view_original => 'Ver o original';

  @override
  String get label_volume_level => 'Volume';

  @override
  String label_volume_percent(Object value) {
    return '$value por cento';
  }

  @override
  String get label_weeks => 'Semanas';

  @override
  String get label_whats_new_1_day_ago => '1 dia atrás';

  @override
  String get label_whats_new_1_hour_ago => '1 hora atrás';

  @override
  String get label_whats_new_1_minute_ago => '1 minuto atrás';

  @override
  String get label_whats_new_1_month_ago => 'Há 1 mês';

  @override
  String get label_whats_new_1_year_ago => 'Há 1 ano';

  @override
  String get label_whats_new_earlier => 'ANTERIORES';

  @override
  String get label_whats_new_last_month => 'MÊS PASSADO';

  @override
  String label_whats_new_multiple_days_ago(Object count) {
    return '$count dias atrás';
  }

  @override
  String label_whats_new_multiple_hours_ago(Object count) {
    return '$count horas atrás';
  }

  @override
  String label_whats_new_multiple_minutes_ago(Object count) {
    return '$count minutos atrás';
  }

  @override
  String label_whats_new_multiple_months_ago(Object count) {
    return 'Há $count meses';
  }

  @override
  String label_whats_new_multiple_year_ago(Object count) {
    return 'Há $count anos';
  }

  @override
  String get label_whats_new_multiple_seconds_ago => 'Há alguns segundos';

  @override
  String get label_whats_new_this_month => 'NESTE MÊS';

  @override
  String get label_whats_new_this_week => 'NESTA SEMANA';

  @override
  String get label_whats_new_today => 'Hoje';

  @override
  String label_yeartext_currently(Object language) {
    return 'Atual: $language';
  }

  @override
  String get label_yeartext_language => 'Idioma do texto do ano';

  @override
  String get label_yeartext_meetings_tab => 'O mesmo da aba Reuniões';

  @override
  String get label_yeartext_off => 'O texto do ano não será exibido';

  @override
  String labels_media_player_elapsed_time(
    Object time_elapsed,
    Object total_duration,
  ) {
    return '$time_elapsed reproduzidos de $total_duration';
  }

  @override
  String get labels_pip_exit => 'Sair do Picture-in-Picture';

  @override
  String get labels_pip_play => 'Picture-in-Picture';

  @override
  String get labels_this_week => 'Esta semana';

  @override
  String get message_access_file_permission_rationale_description =>
      'Isso permitirá que você importe publicações, mídias e backups para o aplicativo. Clique em Permitir na próxima mensagem para habilitar o acesso.';

  @override
  String get message_access_file_permission_rationale_title =>
      'O Everary deseja acessar seus arquivos';

  @override
  String get message_accessibility_narrator_enabled =>
      'Não é possível destacar texto quando o Narrador está ativado.';

  @override
  String get message_accessibility_talkback_enabled =>
      'Não é possível destacar texto quando o TalkBack está ativado.';

  @override
  String get message_accessibility_voiceover_enabled =>
      'Não é possível destacar texto quando o VoiceOver está ativado.';

  @override
  String get message_added_to_playlist => 'Adicionado à playlist';

  @override
  String message_added_to_playlist_name(Object playlistItem) {
    return 'Adicionado à lista de reprodução “$playlistItem”';
  }

  @override
  String get message_auto_update_pubs =>
      'No futuro, você gostaria de atualizar as publicações automaticamente?';

  @override
  String get message_backup_create_explanation =>
      'Salve suas notas, etiquetas, destaques, favoritos e marcadores em um arquivo de backup';

  @override
  String get message_clear_cache => 'Limpando cache...';

  @override
  String get message_catalog_downloading =>
      'Verificando se há novas publicações...';

  @override
  String get message_catalog_fail => 'A verificação falhou';

  @override
  String get message_catalog_new => 'Novas publicações disponíveis';

  @override
  String get message_catalog_success => 'Verificação concluída';

  @override
  String get message_catalog_up_to_date =>
      'Não há novas publicações disponíveis';

  @override
  String get message_checking => 'Conferindo...';

  @override
  String get message_choose_playlist => 'Selecione uma playlist';

  @override
  String get message_coaching_change_speed =>
      'Alterar velocidade de reprodução';

  @override
  String get message_coaching_change_speed_description =>
      'Deslize para cima ou para baixo';

  @override
  String get message_coaching_more_button => 'Botão Mais';

  @override
  String get message_coaching_more_button_description =>
      'Clique para ver mais opções, como \"Excluir\"';

  @override
  String get message_coaching_next_prev_marker =>
      'Próxima marca/Marca anterior';

  @override
  String get message_coaching_next_prev_marker_description =>
      'Deslize para a esquerda ou direita';

  @override
  String get message_coaching_play_pause => 'Pausar/Reproduzir';

  @override
  String get message_coaching_play_pause_description => 'Clique com dois dedos';

  @override
  String get message_coaching_playlists =>
      'Crie playlists de vídeos, áudios e imagens. Para usar ou editar uma playlist, vá para a aba Estudo Pessoal.';

  @override
  String get message_coaching_publications_download =>
      'Para acessar os vídeos, baixe a publicação primeiro.';

  @override
  String get message_confirm_delete => 'Deseja mesmo excluir?';

  @override
  String get message_confirm_stop_download => 'Deseja interromper o download?';

  @override
  String get message_content_not_available =>
      'Este conteúdo não está disponível.';

  @override
  String get message_content_not_available_in_selected_language =>
      'Alguns conteúdos não estão disponíveis no idioma selecionado.';

  @override
  String get message_delete_failure_title => 'Arquivo não excluído';

  @override
  String get message_delete_publication_media =>
      'Esta publicação também inclui um item da aba Mídias. O que você deseja excluir?';

  @override
  String message_delete_publication_media_multiple(Object count) {
    return 'Esta publicação também inclui $count itens da aba Mídias. O que você deseja excluir?';
  }

  @override
  String get message_delete_publication_videos =>
      'Isso também vai excluir os vídeos desta publicação.';

  @override
  String get message_discard_changes => 'Suas alterações não foram salvas.';

  @override
  String get message_discard_changes_title => 'Rejeitar alterações?';

  @override
  String get message_do_not_close_app => 'Não feche o aplicativo.';

  @override
  String get message_download_complete => 'Download concluído';

  @override
  String get message_download_from_jworg =>
      'Ir para esta página no jw.org para baixar os arquivos.';

  @override
  String get message_download_from_jworg_title => 'Baixar arquivos do JW.ORG';

  @override
  String get message_download_publications_for_meeting =>
      'Baixe as publicações acima.';

  @override
  String get message_download_research_guide =>
      'Baixe o Guia de Pesquisa mais recente para ver referências úteis.';

  @override
  String get message_download_will_close_item =>
      'Ao baixar, este item será fechado.';

  @override
  String get message_empty_audio => 'Não há áudio disponível.';

  @override
  String get message_empty_pictures_videos =>
      'Não há imagens ou vídeos disponíveis.';

  @override
  String get message_file_cannot_open =>
      'Não é possível abrir este arquivo no Everary.';

  @override
  String message_file_corrupted(Object filename) {
    return '\"$filename\" não pode ser importado para o Everary porque há algo errado com o arquivo. Baixe o arquivo novamente.';
  }

  @override
  String get message_file_corrupted_title => 'Arquivo corrompido';

  @override
  String message_file_fail_multiple(Object number) {
    return '$number arquivos não foram importados';
  }

  @override
  String get message_file_failed => '1 arquivo não foi importado';

  @override
  String get message_file_found =>
      'Ainda há um arquivo neste local que pode ser importado para o Everary. Gostaria de importá-lo agora?';

  @override
  String message_file_found_multiple(Object number) {
    return 'Ainda há $number arquivos neste local que podem ser importados para o Everary. Gostaria de importá-los agora?';
  }

  @override
  String get message_file_found_title => 'Mais arquivos encontrados';

  @override
  String get message_file_import_complete => 'Importação concluída';

  @override
  String get message_file_import_fail =>
      'Não foi possível importar este arquivo.';

  @override
  String get message_file_importing => '1 arquivo restante';

  @override
  String message_file_importing_multiple(Object number) {
    return '$number arquivos restantes';
  }

  @override
  String get message_file_importing_title => 'Importar arquivos';

  @override
  String message_file_importing_name(Object fileName) {
    return 'Importando arquivo $fileName...';
  }

  @override
  String message_file_missing_pub(Object symbol) {
    return 'A publicação correspondente não foi encontrada. Instale a publicação \"$symbol\" e tente novamente. Se é outra publicação que faz referência a este arquivo, use a função Importar para selecionar o arquivo diretamente.';
  }

  @override
  String get message_file_missing_pub_title => 'Publicação não instalada';

  @override
  String get message_file_not_recognized =>
      'Este arquivo não corresponde a nenhum conteúdo do Everary. Primeiro baixe a publicação correspondente ou selecione outro arquivo.';

  @override
  String get message_file_not_recognized_title => 'Arquivo não reconhecido';

  @override
  String get message_file_not_supported_title => 'Arquivo não suportado';

  @override
  String get message_file_success =>
      '1 arquivo foi verificado e importado para o Everary';

  @override
  String message_file_success_multiple(Object number) {
    return '$number arquivos foram verificados e importados para o Everary';
  }

  @override
  String get message_file_unknown_type =>
      'Não foi possível abrir este arquivo.';

  @override
  String get message_file_wrong => 'O nome do arquivo está incorreto.';

  @override
  String get message_file_wrong_title => 'Arquivo errado';

  @override
  String get message_full_screen_left_swipe =>
      'Para navegar, deslize para a direita.';

  @override
  String get message_full_screen_title => 'Você está no modo de tela inteira';

  @override
  String get message_full_screen_top_swipe =>
      'Para sair da tela inteira, deslize para baixo.';

  @override
  String get message_help_us_improve =>
      'O Everary fechou inesperadamente. Você gostaria de nos enviar informações de diagnóstico? Essas informações nos ajudam a manter o aplicativo funcionando corretamente.';

  @override
  String get message_help_us_improve_title => 'Ajude-nos a melhorar';

  @override
  String get message_import_jwlsl_playlist =>
      'Esse backup contém playlists criadas no Everary Sign Language. Deseja importar as playlists?';

  @override
  String get message_install_failure =>
      'Não foi possível completar a instalação.';

  @override
  String get message_install_failure_description =>
      'O Everary não pôde instalar esta publicação. Baixe a publicação e a instale de novo.';

  @override
  String get message_install_failure_title => 'Falha na instalação';

  @override
  String get message_install_latest =>
      'Atualize o Everary para a versão mais recente para instalar essa publicação.';

  @override
  String get message_install_media_extensions =>
      'Este arquivo requer que você instale a Extensão de Imagem HEIF e as Extensões de Vídeo HEVC da Microsoft Store.';

  @override
  String get message_install_study_edition =>
      'Todos marcadores, textos destacados e notas da Tradução do Novo Mundo serão transferidos para a Edição de Estudo.';

  @override
  String get message_install_study_edition_title =>
      'Instalar a Edição de Estudo';

  @override
  String get message_install_success_study_edition =>
      'As notas e textos destacados da Tradução do Novo Mundo foram transferidos para a Edição de Estudo.';

  @override
  String get message_install_success_title => 'Instalação concluída';

  @override
  String get message_installing => 'Instalando...';

  @override
  String get message_item_unavailable =>
      'O arquivo não está disponível no momento. Tente de novo mais tarde ou importe o arquivo se você o tiver em seu dispositivo.';

  @override
  String get message_item_unavailable_title => 'Item não disponível';

  @override
  String message_large_file_warning(Object size) {
    return 'Este arquivo tem $size MB e vai ocupar muito espaço de seu dispositivo. Você deseja importar o arquivo?';
  }

  @override
  String get message_large_file_warning_title => 'Arquivo grande';

  @override
  String get message_media_starting_may_2016 =>
      'A partir de maio de 2016, as publicações usadas nas reuniões incluirão mídias (áudios e vídeos).';

  @override
  String message_media_up_next(Object title) {
    return 'Próximo: $title';
  }

  @override
  String get message_migration_failure_study_edition =>
      'As notas e textos destacados não foram transferidos para a Edição de Estudo. Exclua e baixe novamente a Edição de Estudo.';

  @override
  String get message_migration_failure_title => 'Falha na transferência';

  @override
  String get message_migration_study_edition =>
      'Aguarde enquanto suas notas e textos destacados são transferidos para a Edição de Estudo. Isso pode demorar um pouco.';

  @override
  String get message_missing_download_location =>
      'Vá para Configurações e selecione um local para fazer o download.';

  @override
  String get message_missing_download_location_title =>
      'Não foi possível fazer o download.';

  @override
  String get message_missing_download_location_windows_n =>
      'Nenhum local de download disponível.';

  @override
  String get message_name_taken => 'Este nome já existe.';

  @override
  String get message_no_audio_programs =>
      'Não há arquivos de áudio neste idioma.';

  @override
  String get message_no_content => 'Nenhum conteúdo disponível';

  @override
  String get message_no_lyrics => 'Nenhuma letra disponível';

  @override
  String get message_no_footnotes => 'Não há notas de rodapé.';

  @override
  String get message_no_internet_audio =>
      'Conecte-se à internet para ver se o áudio está disponível.';

  @override
  String get message_no_internet_audio_programs =>
      'Para ver os arquivos de áudio disponíveis, conecte-se à internet.';

  @override
  String get message_no_internet_connection => 'Conecte-se à internet.';

  @override
  String get message_no_internet_connection_title => 'Sem conexão de internet';

  @override
  String get message_no_internet_language =>
      'Para ver todos os idiomas disponíveis, conecte-se à internet.';

  @override
  String get message_no_internet_media =>
      'Para ver as mídias disponíveis, conecte-se à internet.';

  @override
  String get message_no_internet_meeting =>
      'Conecte-se à internet para ver as programações das reuniões disponíveis.';

  @override
  String get message_no_internet_publications =>
      'Conecte-se à internet para ver as publicações disponíveis.';

  @override
  String get message_no_internet_videos_media =>
      'Para ver os vídeos disponíveis, conecte-se à internet.';

  @override
  String get message_no_items_audios =>
      'Não há áudios disponíveis neste idioma.';

  @override
  String get message_no_items_publications =>
      'Não há publicações disponíveis neste idioma.';

  @override
  String get message_no_items_videos =>
      'Não há vídeos disponíveis neste idioma.';

  @override
  String get message_no_marginal_references => 'Não há referências marginais.';

  @override
  String get message_no_media => 'Baixe um arquivo de áudio ou vídeo.';

  @override
  String get message_no_media_items =>
      'Não há novos arquivos de mídia neste idioma.';

  @override
  String get message_no_media_title => 'Não há mídia disponível';

  @override
  String get message_no_midweek_meeting_content =>
      'Nenhum conteúdo para a reunião de meio de semana para esta data.';

  @override
  String get message_no_weekend_meeting_content =>
      'Nenhum conteúdo para a reunião de fim de semana para esta data.';

  @override
  String get message_no_ministry_publications =>
      'Não há publicações para o ministério neste idioma.';

  @override
  String get message_no_notes => 'Crie suas notas para estudo pessoal';

  @override
  String get message_no_other_bibles =>
      'Não há outras Bíblias com este capítulo.';

  @override
  String get message_no_playlist_items => 'Esta playlist está vazia.';

  @override
  String get message_no_playlists =>
      'Crie playlists para vídeos, áudios e imagens.';

  @override
  String get message_no_study_content => 'Nenhum conteúdo de estudo';

  @override
  String message_no_tags(Object name) {
    return 'Notas com a etiqueta \"$name\" vão aparecer aqui.';
  }

  @override
  String get message_no_topics_found => 'Assunto não encontrado.';

  @override
  String get message_no_verses_available =>
      'Não há capítulos disponíveis para este livro da Bíblia.';

  @override
  String get message_no_videos => 'Não há vídeos neste idioma.';

  @override
  String get message_no_wifi_connection =>
      'Isso pode resultar em cobranças pelo uso do plano de dados. Você pode escolher sempre habilitar o plano de dados em Configurações. Deseja continuar mesmo assim?';

  @override
  String get message_no_wifi_connection_missing_items =>
      'Para reproduzir todos os itens, é necessário estar conectado à internet. Isso pode resultar em cobranças pelo uso do plano de dados. Deseja continuar mesmo assim?';

  @override
  String get message_not_enough_storage =>
      'Não há espaço suficiente para baixar esta publicação. Para mais opções de armazenamento, acesse Configurações.';

  @override
  String get message_not_enough_storage_title => 'Não há espaço suficiente';

  @override
  String get message_offline_mode_enabled => 'Modo offline ativado';

  @override
  String get message_offline_mode =>
      'O acesso à internet está desabilitado no Everary. Deseja continuar mesmo assim?';

  @override
  String get message_offline_mode_multiple_items =>
      'O acesso à internet está desabilitado no Everary. Para reproduzir todos os itens, é necessário estar conectado à internet. Deseja continuar mesmo assim?';

  @override
  String message_offline_terms(Object url) {
    return 'Não foi possível carregar esse documento. Por favor, leia os Termos de uso acessando o link $url em um dispositivo com conexão com a internet antes de aceitar os Termos de uso.';
  }

  @override
  String get message_permission_files =>
      'Para abrir arquivos de outros aplicativos, precisamos acessar os arquivos em seu dispositivo.';

  @override
  String get message_permission_photos =>
      'Isso permite que você salve imagens das publicações.';

  @override
  String get message_permission_title => 'Permissão necessária';

  @override
  String get message_personal_data_backup_confirmation =>
      'Tem certeza? Recomendamos que você faça um backup para depois poder restaurar suas notas e textos destacados.';

  @override
  String get message_personal_data_backup_found_description =>
      'O Everary possui um backup das suas notas e textos destacados que foram perdidos na atualização recente do aplicativo. Qual backup você gostaria de salvar?';

  @override
  String get message_personal_data_backup_found_title => 'Backup encontrado';

  @override
  String get message_personal_data_delete_backup =>
      'Se você já tem o que precisa, é possível excluir o backup das suas notas e textos destacados que foram perdidos. Você não vai conseguir restaurar as notas e textos destacados depois. Gostaria de excluir o backup?';

  @override
  String get message_personal_data_not_enough_storage =>
      'Houve algum problema e o Everary não consegue iniciar. É possível que esteja faltando espaço de armazenamento no seu aparelho.';

  @override
  String get message_personal_data_restore_internal_backup_description =>
      'O Everary possui um backup das suas notas e textos destacados que foram perdidos na atualização recente do aplicativo. Gostaria de restaurar o backup?';

  @override
  String get message_personal_data_update_fail_description =>
      'Suas notas e textos destacados foram perdidos na atualização do aplicativo. Faça um backup para salvar suas notas e textos destacados. Em uma futura atualização do Everary você vai poder restaurar o backup.';

  @override
  String get message_personal_data_update_fail_title =>
      'Houve algum problema...';

  @override
  String get message_playing_pip => 'Tocando vídeo em picture-in-picture';

  @override
  String get message_please_select_a_bible => 'Para começar, baixe uma Bíblia.';

  @override
  String get message_privacy_settings =>
      'Algumas informações essenciais precisam ser transferidas entre nós e o seu dispositivo para que o aplicativo funcione corretamente. Além disso, para lhe fornecer a melhor experiência possível, nós coletamos informações de uso deste aplicativo. Você pode aceitar ou rejeitar essa coleta de informações adicionais de uso e diagnóstico. Ao clicar em \"Aceitar\", você concorda que usemos essas informações para melhorar sua experiência e manter o aplicativo funcionando corretamente. Nenhuma dessas informações vai ser vendida ou usada para fazer propaganda. Você pode ler mais detalhes sobre o nosso uso de informações ou alterar suas configurações a qualquer momento clicando no botão \"Personalizar\" abaixo ou acessando a página de Configurações deste aplicativo.';

  @override
  String get message_privacy_settings_title => 'Configurações de privacidade';

  @override
  String get message_publication_no_videos =>
      'Esta publicação não contém vídeos. Ela é usada como suporte a outros recursos do aplicativo.';

  @override
  String get message_publication_unavailable =>
      'No momento, esta publicação não está disponível. Tente mais tarde.';

  @override
  String get message_publication_unavailable_title =>
      'Publicação não disponível';

  @override
  String message_remove_tag(Object name) {
    return 'Isso vai remover a etiqueta \"$name\" de todos os itens. Suas notas não serão excluídas.';
  }

  @override
  String get message_request_timed_out_title => 'O tempo se esgotou';

  @override
  String get message_restore_a_backup_explanation =>
      'Suas anotações de estudo pessoal neste dispositivo serão substituídas';

  @override
  String get message_restore_confirm_explanation =>
      'Notas, etiquetas, destaques, favoritos, marcadores e playlists neste dispositivo serão substituídos.';

  @override
  String get message_restore_confirm_explanation_playlists =>
      'As playlists neste dispositivo serão substituídas.';

  @override
  String get message_restore_confirm_explanation_updated =>
      'Notas, etiquetas, destaques, favoritos, marcadores e playlists neste dispositivo serão substituídos pelo seguinte backup:';

  @override
  String get message_restore_failed => 'A restauração falhou';

  @override
  String get message_restore_failed_explanation =>
      'Há um problema com o arquivo de backup.';

  @override
  String get message_restore_in_progress => 'Restaurando...';

  @override
  String get message_restore_successful => 'Restauração concluída';

  @override
  String get message_ruby_coaching_tip =>
      'Veja guias de pronúncia em chinês e japonês, quando disponível.';

  @override
  String get message_search_topics_publications =>
      'Busque assuntos ou publicações';

  @override
  String get message_second_window_closed =>
      'A janela da tela secundária foi fechada.';

  @override
  String get message_select_a_bible => 'Selecione uma Bíblia';

  @override
  String get message_select_video_size_title => 'Qualidade';

  @override
  String message_selection_count(Object count) {
    return '$count selecionado(s)';
  }

  @override
  String get message_setting_up => 'Preparando tudo...';

  @override
  String get message_sideload_older_than_current =>
      'O arquivo não foi instalado. Você já tem a mesma versão ou a versão mais recente desta publicação.';

  @override
  String message_sideload_overwrite(Object title) {
    return 'Este arquivo atualizou uma versão antiga de \"$title\".';
  }

  @override
  String get message_sideload_unsupported_version =>
      'Este arquivo não é suportado por esta versão do Everary.';

  @override
  String get message_still_watching =>
      'Não tem graça ficar passando vídeos em uma sala vazia.';

  @override
  String get message_still_watching_title => 'Você ainda está assistindo?';

  @override
  String get message_support_code_invalid =>
      'Verifique seu código e tente novamente.';

  @override
  String get message_support_code_invalid_title => 'Código inválido';

  @override
  String get message_support_enter_code =>
      'Se você tiver um código de suporte, digite-o para habilitar o modo suporte.';

  @override
  String get message_support_read_help =>
      'Encontre respostas a perguntas frequentes sobre o Everary no jw.org.';

  @override
  String get message_support_reset_confirmation =>
      'Tem certeza de que deseja sair do modo suporte?';

  @override
  String get message_support_reset_confirmation_title => 'Modo suporte';

  @override
  String get message_tap_link => 'Clique em um link.';

  @override
  String get message_tap_verse_number => 'Clique num versículo.';

  @override
  String get message_terms_accept =>
      'Ao clicar em \"Aceitar\", você concorda com os nossos Termos de uso. Você pode ler nossos Termos de uso e Política de privacidade a qualquer momento na página de Configurações deste aplicativo.';

  @override
  String get message_terms_of_use =>
      'Por favor, leia nossos Termos de uso. Você precisa ler até o fim do documento antes de poder aceitar:';

  @override
  String get message_this_cannot_be_undone => 'Isso não poderá ser desfeito.';

  @override
  String get message_try_again_later => 'Por favor, tente de novo mais tarde.';

  @override
  String message_unavailable_playlist_media(Object title) {
    return 'Por favor, baixe \"$title\" e tente novamente.';
  }

  @override
  String get message_uninstall_deletes_media =>
      'Se você desinstalar o aplicativo, todas as mídias baixadas serão excluídas.';

  @override
  String message_unrecognized_language_title(Object languageid) {
    return 'Idioma não reconhecido ($languageid)';
  }

  @override
  String get message_update_android_webview =>
      'Para garantir que o conteúdo seja exibido corretamente, acesse a Google Play e instale a última versão do \"Android System WebView\" ou do \"Google Chrome\".';

  @override
  String get message_update_app =>
      'Você precisa atualizar o Everary para receber novas publicações.';

  @override
  String get message_update_in_progress_title => 'Atualização em andamento';

  @override
  String message_update_os(Object version) {
    return 'A próxima atualização do Everary exigirá o $version ou mais recente.';
  }

  @override
  String get message_update_os_description =>
      'Para manter o Everary seguro e confiável, de vez em quando precisamos alterar os requisitos mínimos para rodar o aplicativo. Se possível, atualize seu dispositivo para a versão mais recente do sistema operacional. Se seu dispositivo não puder ser atualizado, você ainda poderá rodar o aplicativo por um tempo, mas deixará de receber atualizações.';

  @override
  String get message_update_os_title => 'Atualização do sistema necessária';

  @override
  String get message_updated_item => 'Disponível atualização deste item.';

  @override
  String get message_updated_publication =>
      'Disponível atualização desta publicação.';

  @override
  String get message_updated_video => 'Disponível atualização deste vídeo.';

  @override
  String get message_updated_video_trim =>
      'Você talvez tenha que editar o vídeo novamente.';

  @override
  String get message_updated_video_trim_title => 'Vídeo atualizado';

  @override
  String get message_verse_not_present =>
      'O versículo selecionado não aparece nesta versão da Bíblia.';

  @override
  String get message_verses_not_present =>
      'Os versículos selecionados não aparecem nesta versão da Bíblia.';

  @override
  String get message_video_import_incomplete =>
      'Nem todos os seus vídeos foram importados.';

  @override
  String get message_video_import_incomplete_titel =>
      'Importação de vídeos incompleta';

  @override
  String get message_video_playback_failed =>
      'Este formato não é compatível com seu dispositivo.';

  @override
  String get message_video_playback_failed_title =>
      'Não foi possível reproduzir o vídeo.';

  @override
  String get message_welcome_to_everary => 'Bem-vindo ao Everary';

  @override
  String get message_app_for_jehovah_witnesses =>
      'Uma aplicação para a vida de uma Testemunha de Jeová';

  @override
  String message_download_daily_text(Object year) {
    return 'Baixar o Texto diário para o ano $year';
  }

  @override
  String get message_whatsnew_add_favorites =>
      'Clique em Mais para adicionar aos favoritos';

  @override
  String get message_whatsnew_audio_recordings =>
      'Ouça gravações da Bíblia e de outras publicações';

  @override
  String get message_whatsnew_bible_gem =>
      'Na Bíblia, clique no ícone do diamante, que aparece ao clicar em um versículo, para ver todo o conteúdo de estudo daquele versículo, incluindo as referências do Guia de Pesquisa.';

  @override
  String get message_whatsnew_bookmarks => 'Marque uma parte do texto.';

  @override
  String get message_whatsnew_create_tags =>
      'Crie etiquetas para organizar suas notas';

  @override
  String get message_whatsnew_download_media =>
      'Baixe áudio e vídeo de uma publicação.';

  @override
  String get message_whatsnew_download_sorting =>
      'Organize suas publicações como quiser';

  @override
  String get message_whatsnew_highlight =>
      'Toque, segure e arraste para destacar.';

  @override
  String get message_whatsnew_highlight_textselection =>
      'Marque o texto enquanto estuda.';

  @override
  String get message_whatsnew_home =>
      'A seção Início mostra o conteúdo que você mais usa';

  @override
  String get message_whatsnew_many_sign_languages =>
      'Agora você pode baixar vídeos em várias línguas de sinais!';

  @override
  String get message_whatsnew_media =>
      'Use a seção Mídia para acessar áudios e vídeos';

  @override
  String get message_whatsnew_meetings =>
      'Veja as publicações que você precisa para as reuniões';

  @override
  String get message_whatsnew_noversion_title => 'Novidades do Everary';

  @override
  String get message_whatsnew_playlists =>
      'Crie playlists com seus vídeos favoritos.';

  @override
  String get message_whatsnew_research_guide =>
      'Baixe o Guia de Pesquisa para ver referências úteis no painel da Bíblia.';

  @override
  String get message_whatsnew_sign_language =>
      'Agora estão disponíveis publicações em línguas de sinais.';

  @override
  String get message_whatsnew_sign_language_migration =>
      'Estamos importando seus vídeos da versão anterior. Isso pode demorar um pouco.';

  @override
  String get message_whatsnew_stream =>
      'Reproduza ou baixe qualquer vídeo ou música.';

  @override
  String get message_whatsnew_stream_video =>
      'Reproduza ou baixe qualquer vídeo.';

  @override
  String get message_whatsnew_study_edition =>
      'A Edição de Estudo da Tradução do Novo Mundo já está disponível!';

  @override
  String get message_whatsnew_take_notes => 'Faça anotações enquanto estuda';

  @override
  String get message_whatsnew_tap_longpress =>
      'Toque na tela para reproduzir. Mantenha pressionado ou clique com o botão direito para baixar.';

  @override
  String message_whatsnew_title(Object version) {
    return 'O que há de novo no Everary $version';
  }

  @override
  String get messages_coaching_appearance_setting_description =>
      'Tema claro ou escuro pode ser selecionado em Configurações.';

  @override
  String get messages_coaching_library_tab_description =>
      'As abas Publicações e Mídias foram combinadas para formar a nova aba Biblioteca.';

  @override
  String get messages_convention_releases_prompt =>
      'Você já assistiu ao congresso deste ano?';

  @override
  String get messages_convention_releases_prompt_watched =>
      'Você já assistiu ao congresso deste ano?';

  @override
  String get messages_convention_theme_2015 => 'Imite a Jesus';

  @override
  String get messages_convention_theme_2016 => 'Continue leal a Jeová';

  @override
  String get messages_convention_theme_2017 => 'Não desista!';

  @override
  String get messages_convention_theme_2018 => 'Tenha coragem!';

  @override
  String get messages_empty_downloads =>
      'As publicações baixadas serão exibidas aqui.';

  @override
  String get messages_empty_favorites =>
      'Suas publicações favoritas serão exibidas aqui.';

  @override
  String get messages_help_download_bibles =>
      'Para baixar outras traduções, vá em Bíblia e selecione Idiomas.';

  @override
  String get messages_internal_publication =>
      'Esta é uma publicação para uso exclusivo das congregações das Testemunhas de Jeová. Ela não deve ser distribuída para o público.';

  @override
  String get messages_internal_publication_title => 'Continuar o download?';

  @override
  String get messages_locked_sd_card =>
      'O seu dispositivo não permite que o Everary salve arquivos no cartão de memória.';

  @override
  String get messages_no_new_publications =>
      'Não há novas publicações neste idioma.';

  @override
  String get messages_no_pending_updates =>
      'Todas as publicações baixadas estão atualizadas.';

  @override
  String get messages_tap_publication_type =>
      'Escolha uma das categorias ao lado.';

  @override
  String get messages_turn_on_pip =>
      'Para reproduzir este vídeo em picture-in-picture, ative essa permissão para o Everary nas configurações do seu dispositivo.';

  @override
  String get navigation_home => 'Início';

  @override
  String get navigation_bible => 'Bíblia';

  @override
  String get navigation_library => 'Biblioteca';

  @override
  String get navigation_workship => 'Adoração';

  @override
  String get navigation_predication => 'Pregação';

  @override
  String get navigation_personal => 'Pessoal';

  @override
  String get navigation_settings => 'Definições';

  @override
  String get navigation_favorites => 'Favoritos';

  @override
  String get navigation_frequently_used => 'Frequentemente Usado';

  @override
  String get navigation_ministry => 'Kit de Ensino';

  @override
  String get navigation_whats_new => 'Novidades';

  @override
  String get navigation_online => 'On-line';

  @override
  String get navigation_official_website => 'Site oficial';

  @override
  String get navigation_online_broadcasting => 'Broadcasting';

  @override
  String get navigation_online_library => 'Biblioteca On-line';

  @override
  String get navigation_online_donation => 'Donativos';

  @override
  String get navigation_online_gitub => 'GitHub do Everary';

  @override
  String get navigation_bible_reading => 'Minha Leitura da Bíblia';

  @override
  String get navigation_workship_assembly_br =>
      'Assembleias de Circuito com Representante da Filial';

  @override
  String get navigation_workship_assembly_co =>
      'Assembleias de Circuito com o Superintendente de Circuito';

  @override
  String get navigation_workship_convention => 'Congresso Regional';

  @override
  String get navigation_workship_life_and_ministry =>
      'Reunião de Meio de Semana';

  @override
  String get navigation_workship_watchtower_study => 'Reunião de Fim de Semana';

  @override
  String get navigation_workship_meetings => 'REUNIÕES';

  @override
  String get navigation_workship_conventions => 'ASSEMBLEIAS';

  @override
  String get navigation_drawer_content_description => 'Painel de navegação';

  @override
  String get navigation_meetings_assembly => 'Assembleia';

  @override
  String get navigation_meetings_assembly_uppercase => 'ASSEMBLEIA';

  @override
  String get navigation_meetings_convention => 'Congresso';

  @override
  String get navigation_meetings_convention_uppercase => 'CONGRESSO';

  @override
  String get navigation_meetings_life_and_ministry => 'Vida e Ministério';

  @override
  String get navigation_meetings_life_and_ministry_uppercase =>
      'VIDA E MINISTÉRIO';

  @override
  String get navigation_meetings_show_media => 'Mostrar mídias';

  @override
  String get navigation_meetings_watchtower_study => 'Estudo de A Sentinela';

  @override
  String get navigation_meetings_watchtower_study_uppercase =>
      'ESTUDO DE A SENTINELA';

  @override
  String get navigation_menu => 'Menu de navegação';

  @override
  String get navigation_notes_and_tag => 'Notas e etiquetas';

  @override
  String get navigation_personal_study => 'Estudo Pessoal';

  @override
  String get navigation_playlists => 'Playlists';

  @override
  String get navigation_publications => 'Publicações';

  @override
  String get navigation_publications_uppercase => 'PUBLICAÇÕES';

  @override
  String get navigation_pubs_by_type => 'Por categoria';

  @override
  String get navigation_pubs_by_type_uppercase => 'POR CATEGORIA';

  @override
  String get pub_attributes_archive => 'Publicações antigas';

  @override
  String get pub_attributes_ao_form => 'Formulário AO';

  @override
  String get pub_attributes_assembly_hall => 'Salinha de assembleias';

  @override
  String get pub_attributes_assembly_convention => 'Assembleia e congresso';

  @override
  String get pub_attributes_b_form => 'Formulário B';

  @override
  String get pub_attributes_bethel => 'Betel';

  @override
  String get pub_attributes_circuit_assembly => 'Assembleia de circuito';

  @override
  String get pub_attributes_circuit_overseer => 'Superintendente de circuito';

  @override
  String get pub_attributes_congregation => 'Congregação';

  @override
  String get pub_attributes_congregation_circuit_overseer =>
      'Superintendente de congregação e de circuito';

  @override
  String get pub_attributes_convention => 'Congresso';

  @override
  String get pub_attributes_convention_invitation => 'Convites do congresso';

  @override
  String get pub_attributes_ca_form => 'Formulário CA';

  @override
  String get pub_attributes_cn_form => 'Formulário CN';

  @override
  String get pub_attributes_co_form => 'Formulário CO';

  @override
  String get pub_attributes_dc_form => 'Formulário DC';

  @override
  String get pub_attributes_design_construction => 'Projeto / construção';

  @override
  String get pub_attributes_drama => 'Produções especiais';

  @override
  String get pub_attributes_dramatic_bible_reading =>
      'Leituras bíblicas dramatizadas';

  @override
  String get pub_attributes_envelope => 'Envelope';

  @override
  String get pub_attributes_examining_the_scriptures => 'Examine as Escrituras';

  @override
  String get pub_attributes_f_form => 'Formulário F';

  @override
  String get pub_attributes_financial => 'Financeiro';

  @override
  String get pub_attributes_invitation => 'Convites';

  @override
  String get pub_attributes_h_form => 'Formulário H';

  @override
  String get pub_attributes_insert => 'Inserto';

  @override
  String get pub_attributes_kingdom_news => 'Notícias do Reino';

  @override
  String get pub_attributes_large_print => 'Letra grande';

  @override
  String get pub_attributes_m_form => 'Formulário M';

  @override
  String get pub_attributes_medical => 'Medicina e saúde';

  @override
  String get pub_attributes_meetings => 'Reuniões';

  @override
  String get pub_attributes_ministry => 'Pregação';

  @override
  String get pub_attributes_music => 'Músicas';

  @override
  String get pub_attributes_ost => 'Banda sonora';

  @override
  String get pub_attributes_outline => 'Esboço';

  @override
  String get pub_attributes_pd_form => 'Formulário PD';

  @override
  String get pub_attributes_poster => 'Cartaz';

  @override
  String get pub_attributes_public => 'Edição para o público';

  @override
  String get pub_attributes_reprint => 'Reimpressão';

  @override
  String get pub_attributes_purchasing => 'Compras';

  @override
  String get pub_attributes_safety => 'Segurança';

  @override
  String get pub_attributes_s_form => 'Formulário S';

  @override
  String get pub_attributes_sad => 'Assembleia especial';

  @override
  String get pub_attributes_script => 'Guion';

  @override
  String get pub_attributes_schools => 'Escolas';

  @override
  String get pub_attributes_sign_language => 'Língua gestual';

  @override
  String get pub_attributes_simplified => 'Edição fácil de ler';

  @override
  String get pub_attributes_study => 'Edição de estudo';

  @override
  String get pub_attributes_study_questions => 'Perguntas de estudo';

  @override
  String get pub_attributes_study_simplified =>
      'Edição de estudo (fácil de ler)';

  @override
  String get pub_attributes_t_form => 'Formulário T';

  @override
  String get pub_attributes_to_form => 'Formulário TO';

  @override
  String get pub_attributes_transcript => 'Transcrição';

  @override
  String get pub_attributes_vocal_rendition => 'Orquestra e coral';

  @override
  String get pub_attributes_web => 'Web';

  @override
  String get pub_attributes_writing_translation => 'Redação / tradução';

  @override
  String get pub_attributes_yearbook =>
      'Anuários e relatórios dos anos de serviço';

  @override
  String get pub_type_audio_programs => 'Áudio';

  @override
  String get pub_type_audio_programs_sign_language =>
      'Músicas e Produções Especiais';

  @override
  String get pub_type_audio_programs_uppercase => 'ÁUDIO';

  @override
  String get pub_type_audio_programs_uppercase_sign_language =>
      'MÚSICAS E PRODUÇÕES ESPECIAIS';

  @override
  String get pub_type_awake => 'Despertai!';

  @override
  String get pub_type_bibles => 'Bíblias';

  @override
  String get pub_type_books => 'Livros';

  @override
  String get pub_type_broadcast_programs => 'Programas da TV JW';

  @override
  String get pub_type_brochures_booklets => 'Brochuras e Livretos';

  @override
  String get pub_type_calendars => 'Calendários';

  @override
  String get pub_type_curriculums => 'Conteúdos das escolas';

  @override
  String get pub_type_forms => 'Formulários';

  @override
  String get pub_type_index => 'Índice';

  @override
  String get pub_type_information_packets => 'Kits informativos';

  @override
  String get pub_type_kingdom_ministry => 'Ministério do Reino';

  @override
  String get pub_type_letters => 'Correspondência';

  @override
  String get pub_type_manuals_guidelines => 'Orientações';

  @override
  String get pub_type_meeting_workbook => 'Apostilas';

  @override
  String get pub_type_other => 'Outros';

  @override
  String get pub_type_programs => 'Programas';

  @override
  String get pub_type_talks => 'Esboços';

  @override
  String get pub_type_tour_items => 'Informações para visitantes';

  @override
  String get pub_type_tracts => 'Folhetos e Convites';

  @override
  String get pub_type_videos => 'Vídeo';

  @override
  String get pub_type_videos_uppercase => 'VÍDEO';

  @override
  String get pub_type_watchtower => 'A Sentinela';

  @override
  String get pub_type_web => 'Séries de Artigos';

  @override
  String get search_all_results => 'Todos os resultados';

  @override
  String get search_bar_search => 'Pesquisa';

  @override
  String get search_commonly_used => 'Mais usados';

  @override
  String get search_match_exact_phrase => 'Achar a expressão exata';

  @override
  String get search_menu_title => 'Pesquisar';

  @override
  String get search_prompt => 'Digite palavras ou um número de página';

  @override
  String search_prompt_languages(Object count) {
    return 'Buscar idiomas ($count)';
  }

  @override
  String search_prompt_playlists(Object count) {
    return 'Buscar playlists ($count)';
  }

  @override
  String get search_results_articles => 'Artigos';

  @override
  String get search_results_none => 'Sem resultados';

  @override
  String get search_results_occurence => '1 ocorrência';

  @override
  String search_results_occurences(Object count) {
    return '$count ocorrências';
  }

  @override
  String get search_results_title => 'Resultados da busca';

  @override
  String search_results_title_with_query(Object query) {
    return 'Resultados para \"$query\"';
  }

  @override
  String search_suggestion_page_number_title(Object number, Object title) {
    return 'Página $number, $title';
  }

  @override
  String get search_suggestions => 'Sugestões';

  @override
  String get search_suggestions_page_number => 'Número da página';

  @override
  String get search_results_per_chronological => 'CRONOLÓGICO';

  @override
  String get search_results_per_top_verses => 'OS MAIS CITADOS';

  @override
  String get search_results_per_occurences => 'OCORRÊNCIAS';

  @override
  String get search_show_less => 'VER MENOS';

  @override
  String get search_show_more => 'VER MAIS';

  @override
  String get search_suggestions_recent => 'Recentes';

  @override
  String get search_suggestions_topics => 'Assuntos';

  @override
  String get search_suggestions_topics_uppercase => 'ASSUNTOS';

  @override
  String get searchview_clear_text_content_description => 'Limpar texto';

  @override
  String get searchview_navigation_content_description => 'Voltar';

  @override
  String get selected => 'Selecionado';

  @override
  String get settings_about => 'Sobre';

  @override
  String get settings_about_uppercase => 'SOBRE';

  @override
  String get settings_acknowledgements => 'Agradecimentos';

  @override
  String get settings_always => 'Sempre';

  @override
  String get settings_always_uppercase => 'SEMPRE';

  @override
  String get settings_appearance => 'Aparência';

  @override
  String get settings_appearance_dark => 'Tema escuro';

  @override
  String get settings_appearance_display => 'Exibição';

  @override
  String get settings_appearance_display_upper => 'EXIBIÇÃO';

  @override
  String get settings_transparent_system_bars =>
      'Barras de sistema transparentes';

  @override
  String get settings_transparent_system_bars_subtitle =>
      'Tornar as barras de sistema superior e inferior transparentes.';

  @override
  String get settings_appearance_light => 'Tema claro';

  @override
  String get settings_appearance_system => 'Padrão do sistema';

  @override
  String get settings_application_version => 'Versão';

  @override
  String get settings_ask_every_time => 'Perguntar todas as vezes';

  @override
  String get settings_ask_every_time_uppercase => 'PERGUNTAR TODAS AS VEZES';

  @override
  String get settings_audio_player_controls =>
      'Controles do reprodutor de áudio';

  @override
  String get settings_auto_update_pubs =>
      'Atualizar publicações automaticamente';

  @override
  String get settings_auto_update_pubs_wifi_only => 'Apenas por Wi-Fi';

  @override
  String get settings_bad_windows_music_library =>
      'A biblioteca de música do Windows não possui local de salvamento. No Explorador de Arquivos, em Bibliotecas\\\\Músicas, abra Propriedades e defina um local de salvamento.';

  @override
  String get settings_bad_windows_video_library =>
      'A biblioteca de vídeos do Windows não possui local de salvamento. No Explorador de Arquivos, em Bibliotecas\\\\Vídeos, abra Propriedades e defina um local de salvamento.';

  @override
  String get settings_cache => 'Cache';

  @override
  String get settings_cache_upper => 'CACHE';

  @override
  String get settings_catalog_date => 'Data do catálogo de publicações';

  @override
  String get settings_library_date => 'Data da Biblioteca';

  @override
  String get settings_category_app_uppercase => 'APLICATIVO';

  @override
  String get settings_category_download => 'Exibição e downloads';

  @override
  String get settings_category_download_uppercase => 'EXIBIÇÃO E DOWNLOADS';

  @override
  String get settings_category_legal => 'Legal';

  @override
  String get settings_category_legal_uppercase => 'LEGAL';

  @override
  String get settings_category_playlists_uppercase => 'PLAYLISTS';

  @override
  String settings_category_privacy_subtitle(
    Object settings_how_jwl_uses_your_data,
  ) {
    return 'Algumas informações essenciais precisam ser transferidas entre nós e o seu dispositivo para que o aplicativo funcione corretamente. Nenhuma dessas informações vai ser vendida ou usada para fazer propaganda. Para saber mais, por favor, leia $settings_how_jwl_uses_your_data.';
  }

  @override
  String get settings_default_end_action => 'Ação final padrão';

  @override
  String get settings_download_over_cellular =>
      'Usar plano de dados para download';

  @override
  String get settings_download_over_cellular_subtitle =>
      'Isso poderá resultar em cobranças na sua conta.';

  @override
  String get settings_how_jwl_uses_your_data =>
      'Como o Everary usa suas informações';

  @override
  String get settings_languages => 'Idioma';

  @override
  String get settings_languages_upper => 'IDIOMAS';

  @override
  String get settings_language_app => 'Idioma da Aplicação';

  @override
  String get settings_language_library => 'Idioma da Biblioteca';

  @override
  String get settings_license => 'Contrato de licença';

  @override
  String get settings_license_agreement => 'Contrato de licença';

  @override
  String get settings_main_color => 'Cor Principal';

  @override
  String get settings_main_books_color => 'Cor dos livros da Bíblia';

  @override
  String get settings_never => 'Nunca';

  @override
  String get settings_never_uppercase => 'NUNCA';

  @override
  String get settings_notifications => 'Notificações e Lembretes';

  @override
  String get settings_notifications_upper => 'NOTIFICAÇÕES E LEMBRETES';

  @override
  String get settings_notifications_daily_text => 'Lembrete do Texto Diário';

  @override
  String settings_notifications_hour(Object hour) {
    return 'Hora do lembrete: $hour';
  }

  @override
  String get settings_notifications_bible_reading =>
      'Lembrete da leitura da Bíblia';

  @override
  String get settings_notifications_download_file =>
      'Notificações de arquivo baixado';

  @override
  String get settings_notifications_download_file_subtitle =>
      'Uma notificação é enviada toda vez que um arquivo é baixado.';

  @override
  String get settings_offline_mode => 'Modo off-line';

  @override
  String get settings_offline_mode_subtitle =>
      'Controle o uso de dados móveis por desabilitar o acesso do Everary à internet.';

  @override
  String get settings_open_source_licenses => 'Licenças de código aberto';

  @override
  String get settings_play_video_second_display =>
      'Reproduzir o vídeo em uma tela secundária';

  @override
  String get settings_privacy => 'Privacidade';

  @override
  String get settings_privacy_policy => 'Política de privacidade';

  @override
  String get settings_privacy_uppercase => 'PRIVACIDADE';

  @override
  String get settings_send_diagnostic_data =>
      'Enviar informações de diagnóstico';

  @override
  String get settings_send_diagnostic_data_subtitle =>
      'Gostaríamos de coletar informações quando o aplicativo fechar inesperadamente ou apresentar um erro. Usamos essas informações apenas para manter o aplicativo funcionando corretamente.';

  @override
  String get settings_send_usage_data => 'Enviar informações de uso';

  @override
  String get settings_send_usage_data_subtitle =>
      'Gostaríamos de coletar informações sobre como você usa e interage com este aplicativo. Usamos essas informações apenas para melhorar o aplicativo, o que inclui a aparência, desempenho e estabilidade dele.';

  @override
  String get settings_start_action => 'Iniciar ação';

  @override
  String get settings_stop_all_downloads => 'Interromper todos os downloads';

  @override
  String get settings_storage_device => 'Armazenamento interno';

  @override
  String get settings_storage_external => 'Cartão de memória';

  @override
  String get settings_storage_folder_title_audio_programs =>
      'Baixar arquivos de áudio em';

  @override
  String get settings_storage_folder_title_media =>
      'Escolha onde salvar as mídias';

  @override
  String get settings_storage_folder_title_videos =>
      'Baixar arquivos de vídeo em';

  @override
  String settings_storage_free_space(Object free, Object total) {
    return '$free livre(s) de $total';
  }

  @override
  String get settings_stream_over_cellular =>
      'Usar plano de dados para exibição';

  @override
  String get settings_subtitles => 'Legendas';

  @override
  String get settings_subtitles_not_available => 'Não disponíveis';

  @override
  String get settings_suggestions => 'Sugestões e Bugs';

  @override
  String get settings_suggestions_upper => 'SUGESTÕES E BUGS';

  @override
  String get settings_suggestions_send => 'Enviar uma sugestão';

  @override
  String get settings_suggestions_subtitle =>
      'Escreva sua sugestão em um campo que será enviado automaticamente ao desenvolvedor.';

  @override
  String get settings_bugs_send => 'Descrever um bug encontrado';

  @override
  String get settings_bugs_subtitle =>
      'Descreva seu bug em um campo que será enviado automaticamente ao desenvolvedor.';

  @override
  String get settings_support => 'Suporte';

  @override
  String get settings_terms_of_use => 'Termos de uso';

  @override
  String get settings_userdata => 'Cópia de segurança';

  @override
  String get settings_userdata_upper => 'CÓPIA DE SEGURANÇA';

  @override
  String get settings_userdata_import => 'Importar cópia de segurança';

  @override
  String get settings_userdata_export => 'Exportar cópia de segurança';

  @override
  String get settings_userdata_reset => 'Redefinir esta cópia de segurança';

  @override
  String get settings_userdata_export_jwlibrary =>
      'Exportar dados do usuário para o JW Library';

  @override
  String get settings_video_display => 'Exibir vídeo';

  @override
  String get settings_video_display_uppercase => 'EXIBIÇÃO DE VÍDEO';

  @override
  String message_download_publication(Object publicationTitle) {
    return 'Deseja baixar “$publicationTitle”?';
  }

  @override
  String get message_import_data =>
      'Importação de dados do aplicativo em andamento…';

  @override
  String get label_sort_title_asc => 'Título (A-Z)';

  @override
  String get label_sort_title_desc => 'Título (Z-A)';

  @override
  String get label_sort_year_asc => 'Ano (Mais antigo)';

  @override
  String get label_sort_year_desc => 'Ano (Mais recente)';

  @override
  String get label_sort_symbol_asc => 'Símbolo (A-Z)';

  @override
  String get label_sort_symbol_desc => 'Símbolo (Z-A)';

  @override
  String get message_delete_publication => 'Publicação excluída';

  @override
  String get message_update_cancel => 'Atualização cancelada';

  @override
  String get message_download_cancel => 'Download cancelado';

  @override
  String message_item_download_title(Object title) {
    return '« $title » não está baixado';
  }

  @override
  String message_item_download(Object title) {
    return 'Gostaria de baixar « $title »?';
  }

  @override
  String message_meeting_week_download_title(Object end, Object start) {
    return 'Semaine du $start au $end non téléchargée';
  }

  @override
  String message_meeting_week_download(Object title) {
    return 'Cette semaine fait partie de « $title ». Souhaitez-vous télécharger cette publication pour la consulter ?';
  }

  @override
  String message_item_downloading(Object title) {
    return 'Baixando « $title »';
  }

  @override
  String get message_confirm_userdata_reset_title => 'Confirmar redefinição';

  @override
  String get message_confirm_userdata_reset =>
      'Tem certeza de que deseja redefinir este backup? Você perderá todos os seus dados do seu estudo individual. Esta ação é irreversível.';

  @override
  String get message_exporting_userdata => 'Exportando dados...';

  @override
  String get message_delete_userdata_title => 'Backup excluído';

  @override
  String get message_delete_userdata => 'O backup foi excluído com sucesso.';

  @override
  String message_file_not_supported_1_extension(Object extention) {
    return 'O arquivo deve ter uma extensão $extention.';
  }

  @override
  String message_file_not_supported_2_extensions(
    Object exention1,
    Object extention2,
  ) {
    return 'O arquivo deve ter uma extensão $exention1 ou $extention2.';
  }

  @override
  String message_file_not_supported_multiple_extensions(Object extensions) {
    return 'O arquivo deve ter uma das seguintes extensões: $extensions.';
  }

  @override
  String get message_file_error_title => 'Erro com o arquivo';

  @override
  String message_file_error(Object extension) {
    return 'O arquivo $extension selecionado está corrompido ou inválido. Verifique o arquivo e tente novamente.';
  }

  @override
  String get message_publication_invalid_title => 'Publicação errada';

  @override
  String message_publication_invalid(Object symbol) {
    return 'O arquivo .jwpub selecionado não corresponde à publicação necessária. Escolha uma publicação com o símbolo « $symbol ».';
  }

  @override
  String get message_import_playlist_successful =>
      'Importação da lista de reprodução bem-sucedida.';

  @override
  String get message_userdata_reseting => 'Redefinindo backup...';

  @override
  String get message_download_in_progress => 'Download em andamento...';

  @override
  String label_tag_notes(Object count) {
    return '$count notas';
  }

  @override
  String label_tags_and_notes(Object count1, Object count2) {
    return '$count1 categorias e $count2 notas';
  }

  @override
  String get message_delete_playlist_title => 'Excluir lista de reprodução';

  @override
  String message_delete_playlist(Object name) {
    return 'Esta ação excluirá permanentemente a lista de reprodução \"$name\".';
  }

  @override
  String message_delete_item(Object item) {
    return '“$item” foi excluído';
  }

  @override
  String message_app_up_to_date(Object currentVersion) {
    return 'Nenhuma atualização disponível (versão atual: $currentVersion)';
  }

  @override
  String get message_app_update_available => 'Nova versão disponível';

  @override
  String message_whats_new(Object version) {
    return 'What\'s New in $version';
  }

  @override
  String get label_next_meeting => 'PRÓXIMA REUNIÃO';

  @override
  String label_date_next_meeting(Object date, Object hour, Object minute) {
    return '$date às $hour:$minute';
  }

  @override
  String get label_workship_public_talk_choosing =>
      'Escolha o número do discurso aqui...';

  @override
  String get action_public_talk_replace => 'Substituir discurso';

  @override
  String get action_public_talk_choose => 'Escolher um discurso';

  @override
  String get action_public_talk_remove => 'Eliminar discurso';

  @override
  String get action_congregations => 'Assembleias Locais';

  @override
  String get congregations_edit_title => 'Editar congregação local';

  @override
  String get congregations_name => 'Nome';

  @override
  String congregations_midweek(Object day, Object time) {
    return 'A meio da semana: $day às $time';
  }

  @override
  String congregations_weekend(Object day, Object time) {
    return 'Fim de semana: $day às $time';
  }

  @override
  String get congregations_go_there => 'Ir para lá';

  @override
  String get congregations_all_updated =>
      'Todas as congregações foram atualizadas.';

  @override
  String get action_meeting_management => 'Planejamento das Reuniões';

  @override
  String get action_brothers_and_sisters => 'Irmãos e Irmãs';

  @override
  String get action_blocking_horizontally_mode => 'Bloqueio Horizontal';

  @override
  String get action_qr_code => 'Gerar um código QR';

  @override
  String get action_scan_qr_code => 'Ler um Código QR';

  @override
  String get settings_page_transition => 'Transição de página';

  @override
  String get settings_page_transition_bottom => 'Transição por baixo';

  @override
  String get settings_page_transition_right => 'Transição pela direita';

  @override
  String get label_research_all => 'TUDO';

  @override
  String get label_research_wol => 'WOL';

  @override
  String get label_research_bible => 'BÍBLIA';

  @override
  String get label_research_verses => 'VERSÍCULOS';

  @override
  String get label_research_images => 'IMAGENS';

  @override
  String get label_research_notes => 'NOTAS';

  @override
  String get label_research_inputs_fields => 'CAMPOS';

  @override
  String get label_research_wikipedia => 'WIKIPÉDIA';

  @override
  String get meps_language => 'T';

  @override
  String get label_icon_commentary => 'Nota de estudo';

  @override
  String get label_verses_side_by_side => 'Versículos lado a lado';

  @override
  String get message_verses_side_by_side =>
      'Exibir as duas primeiras traduções lado a lado';

  @override
  String get settings_menu_display_upper => 'MENU';

  @override
  String get settings_show_publication_description =>
      'Mostrar descrição das publicações';

  @override
  String get settings_show_publication_description_subtitle =>
      'Mostrar a descrição do site abaixo do título.';

  @override
  String get settings_show_document_description =>
      'Mostrar descrição para os documentos';

  @override
  String get settings_show_document_description_subtitle =>
      'Mostrar a descrição do site abaixo dos documentos.';

  @override
  String get settings_menu_auto_open_single_document =>
      'Abrir o documento diretamente';

  @override
  String get settings_menu_auto_open_single_document_subtitle =>
      'Se houver apenas um documento, abra-o sem exibir o menu.';

  @override
  String get settings_display_preferences_upper => 'EXIBIÇÃO';

  @override
  String get settings_show_preaching_tab => 'Mostrar a aba Pregação';

  @override
  String get settings_show_preaching_tab_subtitle =>
      'Mostra ou oculta a aba Pregação na barra de navegação.';

  @override
  String get settings_first_dialog_docked => 'Primeira janela fixada embaixo';

  @override
  String get settings_first_dialog_docked_subtitle =>
      'Na vertical, a primeira janela (versículos, notas…) fica ancorada na parte inferior da tela e se expande para cima. Caso contrário, continua sendo uma janela flutuante. Reabra-a para aplicar.';

  @override
  String get settings_new_design => 'Novo design (beta)';

  @override
  String get settings_new_design_subtitle =>
      'Experimente a nova aparência do aplicativo. Ela será ativada por padrão em janeiro.';

  @override
  String get settings_appearance_frequently_used =>
      'Publicações utilizadas frequentemente';

  @override
  String get settings_appearance_frequently_used_subtitle =>
      'Apresentar as publicações mais utilizadas na página inicial abaixo da secção \"Favoritos\"';

  @override
  String get action_all_selection => 'Selecionar tudo';

  @override
  String get action_translate => 'Traduzir';

  @override
  String get action_open_in_everary => 'Abrir no Everary';

  @override
  String get action_open_document => 'Abrir documento';

  @override
  String get search_scope_article => 'No mesmo artigo';

  @override
  String get search_scope_paragraph => 'No mesmo parágrafo';

  @override
  String get search_scope_sentence => 'Na mesma frase';

  @override
  String get forebears_subtitle => 'Origem dos nomes';

  @override
  String get forebears_search_hint => 'Pesquisar um nome ou sobrenome...';

  @override
  String forebears_count_description(Object count) {
    return 'Aproximadamente $count pessoas têm este nome';
  }

  @override
  String get forebears_prevalent_label => 'Mais prevalente:';

  @override
  String get forebears_density_label => 'Maior densidade:';

  @override
  String get forebears_map_title => 'Mapa de distribuição';

  @override
  String get forebears_table_title => 'Distribuição por país';

  @override
  String get forebears_external_link => 'Ver mais informações no Forebears';

  @override
  String get forebears_incidence_label => 'Incidência:';

  @override
  String get forebears_frequency_label => 'Frequência:';

  @override
  String get forebears_rank_label => 'Classificação:';

  @override
  String get forebears_gender_stats_title => 'Distribuição por gênero';

  @override
  String get forebears_table_header_place => 'Lugar';

  @override
  String get forebears_table_header_incidence => 'Incidência';

  @override
  String get forebears_table_header_rank => 'Classificação';

  @override
  String get forebears_empty_state_text =>
      'Pesquise um nome ou sobrenome no Forebears para conhecer sua distribuição mundial.';

  @override
  String get forebears_type_surname => 'Sobrenome';

  @override
  String get forebears_type_firstname => 'Primeiro nome';

  @override
  String forebears_frequency_format(Object ratio, Object total) {
    return '$ratio em cada $total';
  }

  @override
  String get forebears_unknown => 'Desconhecido';

  @override
  String get action_quit => 'Sair';

  @override
  String get message_quit_app =>
      'Tem certeza de que deseja sair do aplicativo Everary?';

  @override
  String get sort_relevance => 'Relevância';

  @override
  String get sort_newest => 'Mais recentes';

  @override
  String get sort_oldest => 'Mais antigos';

  @override
  String get settings_cloud_userdata_import => 'Recuperar dados da nuvem';

  @override
  String get settings_cloud_userdata_export => 'Salvar na nuvem';

  @override
  String get settings_cloud_userdata => 'Nuvem';

  @override
  String get settings_cloud_userdata_upper => 'NUVEM';

  @override
  String get message_file_format_title => 'Formato de ficheiro inválido';

  @override
  String message_file_format_error(Object wrongExtension) {
    return 'O ficheiro selecionado ($wrongExtension) não está no formato correto.';
  }

  @override
  String message_file_format_expected(Object expectedFormatsText) {
    return 'Formatos esperados: $expectedFormatsText';
  }

  @override
  String message_export_playlist_failed_content(Object playlistName) {
    return 'Não foi possível exportar a lista de reprodução \"$playlistName\".';
  }

  @override
  String action_download_videos_label(Object label) {
    return 'Transferir vídeos em $label';
  }

  @override
  String get message_tag_already_exist_title => 'A categoria já existe';

  @override
  String message_tag_already_exist_content(Object tagName) {
    return 'A categoria \"$tagName\" já existe.';
  }

  @override
  String message_file_format_error_multiple(Object invalidFilesList) {
    return 'Os seguintes ficheiros não têm uma extensão permitida:\\n- $invalidFilesList';
  }

  @override
  String get label_research_dictionary => 'DICIONÁRIO';

  @override
  String get terms_title => 'Termos de Uso';

  @override
  String get terms_last_update => 'Última atualização: 13 de outubro de 2026';

  @override
  String get terms_intro =>
      'Bem-vindo ao aplicativo Everary. Ao baixar, instalar ou usar este aplicativo, você aceita sem reservas estes Termos de Uso. Se você não aceitar estes termos, por favor, não use o aplicativo.';

  @override
  String get terms_scroll_to_accept =>
      'Role até o final do documento para poder aceitar.';

  @override
  String get terms_must_accept =>
      'Você deve aceitar estes termos para poder usar o aplicativo.';

  @override
  String get terms_article_1_title =>
      'Artigo 1 – Objeto e descrição do serviço';

  @override
  String get terms_article_1_p1 =>
      'Everary é um aplicativo de terceiros e independente, destinado a ajudar seus usuários a gerenciar, consultar e organizar seus dados e conteúdos pessoais relacionados à sua vida cristã.';

  @override
  String get terms_article_1_notice_title =>
      'Aviso importante de não afiliação';

  @override
  String get terms_article_1_notice_text =>
      'Everary é um aplicativo estritamente independente. Ele não é de forma alguma afiliado, associado, autorizado, apoiado, patrocinado ou oficialmente vinculado à Watch Tower Bible and Tract Society of Pennsylvania, ao site JW.ORG ou a qualquer outra entidade ou marca oficial relacionada ao aplicativo Everary.';

  @override
  String get terms_article_2_title =>
      'Artigo 2 – Acessibilidade e manutenção do serviço';

  @override
  String get terms_article_2_p1 =>
      'O editor se esforça para manter o aplicativo disponível e funcional. No entanto,';

  @override
  String get terms_article_2_p1_highlight =>
      'o editor de forma alguma garante a manutenção vitalícia, a continuidade ou a disponibilidade ininterrupta do aplicativo.';

  @override
  String get terms_article_2_p2_intro =>
      'O editor se reserva o direito, a qualquer momento, sem aviso prévio e sem indenização:';

  @override
  String get terms_article_2_p2_item1 =>
      'modificar, suspender, interromper ou encerrar permanentemente o acesso a todo ou parte do aplicativo;';

  @override
  String get terms_article_2_p2_item2 =>
      'realizar atualizações, correções de bugs ou intervenções de manutenção.';

  @override
  String get terms_article_3_title =>
      'Artigo 3 – Proibição de redistribuição e compartilhamento (arquivo de instalação)';

  @override
  String get terms_article_3_p1_label => 'Licença de uso pessoal:';

  @override
  String get terms_article_3_p1_text =>
      'o aplicativo é disponibilizado para uso estritamente pessoal, privado e não comercial.';

  @override
  String get terms_article_3_p2_label => 'Proibição de compartilhamento:';

  @override
  String get terms_article_3_p2_text =>
      'é estritamente proibido redistribuir, compartilhar, re-hospedar, vender, alugar, sublicenciar ou distribuir o arquivo de instalação (APK ou qualquer outro formato) do aplicativo Everary a terceiros, sob qualquer forma, sem a autorização prévia e expressa por escrito do editor.';

  @override
  String get terms_article_3_p3 =>
      'Qualquer compartilhamento ou distribuição não autorizada do arquivo de instalação constitui uma violação destes Termos de Uso e pode resultar na revogação imediata do direito de usar o aplicativo.';

  @override
  String get terms_article_4_title =>
      'Artigo 4 – Gestão e backup dos dados do usuário';

  @override
  String get terms_article_4_p1_label => 'Responsabilidade do usuário:';

  @override
  String get terms_article_4_p1_text =>
      'o usuário é o único responsável pelos dados, arquivos e conteúdos que insere, importa, faz backup, modifica ou manipula no aplicativo (especialmente o arquivo .jwlibrary).';

  @override
  String get terms_article_4_p2_intro =>
      'Exclusão de responsabilidade: o editor não poderá, em hipótese alguma, ser responsabilizado em caso de:';

  @override
  String get terms_article_4_p2_item1 =>
      'perda, corrupção, alteração, exclusão ou deterioração, parcial ou total, do banco de dados ou arquivos pessoais;';

  @override
  String get terms_article_4_p2_item2 =>
      'mau funcionamento ou erro durante a importação ou exportação de arquivos de backup;';

  @override
  String get terms_article_4_p2_item3 =>
      'incompatibilidade ou corrupção do banco de dados decorrente de uma atualização do sistema operacional, do hardware do usuário ou do aplicativo.';

  @override
  String get terms_article_4_p3 =>
      'É altamente recomendável que o usuário faça backups regulares e independentes de seus dados em uma mídia externa segura.';

  @override
  String get terms_article_5_title =>
      'Artigo 5 – Dados pessoais e confidencialidade';

  @override
  String get terms_article_5_p1 =>
      'O editor não coleta nenhum dado de uso: o aplicativo não integra nenhuma ferramenta de medição de audiência, publicidade ou rastreamento. Seus dados pessoais (arquivo .jwlibrary, notas, etc.) permanecem no seu dispositivo e não são transmitidos ao editor.';

  @override
  String get terms_article_5_p2_intro =>
      'Apenas as seguintes informações são processadas, e somente se você usar o recurso de feedback:';

  @override
  String get terms_article_5_p2_item1 =>
      'seu primeiro nome, sobrenome e data de nascimento;';

  @override
  String get terms_article_5_p2_item2 =>
      'o conteúdo do feedback que você escreve.';

  @override
  String get terms_article_5_p3 =>
      'Essas informações são usadas exclusivamente para encontrar sua «conta» para que você possa enviar feedback e visualizá-lo. Elas não são vendidas, alugadas ou usadas para fins publicitários ou comerciais.';

  @override
  String get terms_article_5_p4 =>
      'Este tratamento é baseado no seu consentimento, que você fornece ao inserir voluntariamente essas informações. O recurso de feedback é opcional: o aplicativo continua utilizável sem ele. Os dados são mantidos pelo tempo necessário para a operação deste serviço e, em seguida, excluídos mediante simples solicitação.';

  @override
  String get terms_article_5_p5 =>
      'De acordo com o GDPR e a lei de proteção de dados, você tem o droit de acesso, retificação, exclusão, oposição, limitação e portabilidade de seus dados. Para exercê-los, entre em contato com o editor no seguinte endereço: nodemse.bourmault@gmail.com. Você também pode apresentar uma reclamação à CNIL (www.cnil.fr).';

  @override
  String get terms_article_6_title => 'Artigo 6 – Conteúdos de terceiros';

  @override
  String get terms_article_6_p1 =>
      'O aplicativo pode exibir ou dar acesso a conteúdos pertencentes a terceiros (textos, publicações, mídias, etc.). Esses conteúdos continuam sendo propriedade exclusiva de seus detentores e permanecem sujeitos aos seus próprios termos de uso. O editor não é responsável por sua disponibilidade, precisão ou conteúdo.';

  @override
  String get terms_article_7_title => 'Artigo 7 – Propriedade intelectual';

  @override
  String get terms_article_7_p1 =>
      'A arquitetura, a estrutura, o design, a interface gráfica e o código-fonte do aplicativo Everary são propriedade exclusiva de seu editor, com exceção de elementos sob licença livre e componentes de terceiros.';

  @override
  String get terms_article_7_p2 =>
      'Todas as marcas comerciais, logotipos, nomes de domínio e outros elementos de propriedade intelectual pertencentes a terceiros (incluindo Everary e JW.ORG) permanecem como propriedade exclusiva de seus respectivos proprietários.';

  @override
  String get terms_article_8_title =>
      'Artigo 8 – Limitação de responsabilidade';

  @override
  String get terms_article_8_p1 =>
      'O aplicativo é fornecido \"no estado em que se encontra\" («as is») e \"conforme a disponibilidade\", sem garantia de qualquer tipo, expressa ou implícita.';

  @override
  String get terms_article_8_p2 =>
      'Dentro dos limites permitidos pela lei, o editor não poderá, em hipótese alguma, ser responsabilizado por quaisquer danos diretos, indiretos, incidentais, especiais ou consequenciais (incluindo, sem limitação, perda de dados, perda de tempo, interrupção de negócios ou mau funcionamento do dispositivo) decorrentes do uso ou da incapacidade de usar o aplicativo.';

  @override
  String get terms_article_9_title =>
      'Artigo 9 – Modificação dos Termos de Uso';

  @override
  String get terms_article_9_p1 =>
      'O editor se reserva o direito de modificar estes Termos de Uso a qualquer momento. As modificações entram em vigor assim que são publicadas no aplicativo ou no suporte oficial do serviço. Você pode ser solicitado a aceitar os termos de uso novamente após uma modificação significativa. O uso continuado do aplicativo após a publicação das modificações constitui aceitação plena e integral dos novos termos.';

  @override
  String get terms_article_10_title =>
      'Artigo 10 – Lei aplicável e jurisdição competente';

  @override
  String get terms_article_10_p1 =>
      'Estes Termos de Uso são regidos pela lei francesa. Qualquer litígio relativo à sua interpretação, validade ou execução está sujeito à jurisdição dos tribunais franceses competentes, ressalvadas as regras imperativas de jurisdição aplicáveis aos consumidores.';

  @override
  String get feedback_title => 'Feedback do Utilizador';

  @override
  String get feedback_empty_matching =>
      'Nenhum feedback corresponde aos seus critérios.';

  @override
  String get feedback_empty => 'Ainda não há feedback';

  @override
  String get feedback_comment_hint => 'Adicionar um comentário...';

  @override
  String get feedback_edit => 'Editar o meu feedback';

  @override
  String get feedback_new => 'Novo feedback';

  @override
  String get feedback_add_image => 'Adicionar imagem';

  @override
  String get feedback_sort => 'Ordenar';

  @override
  String get feedback_sort_popular => 'Mais populares';

  @override
  String get feedback_sort_recent => 'Mais recentes';

  @override
  String get feedback_sort_updated => 'Última atividade';

  @override
  String get feedback_sort_comments => 'Mais comentados';

  @override
  String get feedback_admin_banner =>
      'Modo de administrador — podes editar tudo, eliminar e alterar os estados.';

  @override
  String feedback_admin_banner_named(Object name) {
    return 'Modo de administrador · $name — podes editar tudo, eliminar e alterar os estados.';
  }

  @override
  String get feedback_stat_feedbacks => 'Comentários';

  @override
  String get feedback_stat_in_progress => 'Em andamento';

  @override
  String get feedback_stat_resolved => 'Resolvidos';

  @override
  String get feedback_stat_mine => 'Meus';

  @override
  String get feedback_filter_all => 'Tudo';

  @override
  String get feedback_filter_mine => 'Meus comentários';

  @override
  String get feedback_filter_all_statuses => 'Todos os estados';

  @override
  String get feedback_answered_uppercase => 'RESPONDIDO';

  @override
  String get feedback_admin_actions => 'Ações de administrador';

  @override
  String get feedback_change_status => 'Alterar estado';

  @override
  String get feedback_change_priority => 'Alterar prioridade';

  @override
  String get feedback_official_response => 'Resposta oficial';

  @override
  String get feedback_pin => 'Fixar';

  @override
  String get feedback_unpin => 'Desafixar';

  @override
  String get feedback_lock_comments => 'Bloquear comentários';

  @override
  String get feedback_unlock_comments => 'Desbloquear';

  @override
  String get feedback_detail_title => 'Detalhe';

  @override
  String get feedback_not_found => 'Este comentário já não existe.';

  @override
  String get feedback_pinned_uppercase => 'FIXADO';

  @override
  String feedback_edited_suffix(Object date) {
    return ' · editado $date';
  }

  @override
  String get feedback_no_description => 'Sem descrição.';

  @override
  String get feedback_copied => 'Copiado';

  @override
  String get feedback_admin_panel => 'Painel de administrador';

  @override
  String get feedback_status => 'Estado';

  @override
  String get feedback_priority => 'Prioridade';

  @override
  String get feedback_pin_to_top => 'Fixar no topo da lista';

  @override
  String get feedback_team_response => 'Resposta da equipa';

  @override
  String get feedback_technical_info => 'Informações técnicas';

  @override
  String get feedback_system => 'Sistema';

  @override
  String get feedback_device => 'Dispositivo';

  @override
  String get feedback_created_on => 'Criado a';

  @override
  String get feedback_updated_on => 'Atualizado a';

  @override
  String get feedback_history => 'Histórico';

  @override
  String feedback_created_by(Object name) {
    return 'Criado por $name';
  }

  @override
  String feedback_status_changed(Object status) {
    return 'Estado → $status';
  }

  @override
  String feedback_status_changed_by(Object name, Object status) {
    return 'Estado → $status por $name';
  }

  @override
  String feedback_comments_count(Object count) {
    return 'Comentários ($count)';
  }

  @override
  String get feedback_sort_comments_tooltip => 'Ordenar comentários';

  @override
  String get feedback_comments_oldest => 'Mais antigos';

  @override
  String get feedback_comments_newest => 'Mais recentes';

  @override
  String get feedback_comments_top => 'Mais gostados';

  @override
  String get feedback_no_comments => 'Sem comentários. Sê o primeiro a reagir!';

  @override
  String get feedback_official_uppercase => 'OFICIAL';

  @override
  String get feedback_edited => '(editado)';

  @override
  String get feedback_reply => 'Responder';

  @override
  String get feedback_edit_comment => 'Editar comentário';

  @override
  String get feedback_comment => 'Comentário';

  @override
  String get feedback_delete_confirm_title => 'Eliminar?';

  @override
  String get feedback_delete_reply_confirm => 'Eliminar este comentário?';

  @override
  String get feedback_delete_comment_confirm =>
      'Eliminar este comentário? As respostas também serão eliminadas.';

  @override
  String get feedback_comments_locked => 'Os comentários estão bloqueados.';

  @override
  String feedback_reply_to(Object name) {
    return 'Responder a $name';
  }

  @override
  String get feedback_post_as_official => 'Publicar como resposta oficial';

  @override
  String get transfer_title => 'Transferência Rápida';

  @override
  String get transfer_ready => 'Pronto para transferência';

  @override
  String get transfer_unknown_device => 'Dispositivo desconhecido';

  @override
  String get transfer_receive => 'Receber';

  @override
  String get transfer_waiting_for_send => 'A aguardar o envio';

  @override
  String get transfer_send => 'Enviar';

  @override
  String get transfer_search_for_device => 'Procurar dispositivo';

  @override
  String get transfer_searching_devices =>
      'A procurar dispositivos próximos...';

  @override
  String get transfer_waiting_for_connection => 'A aguardar ligação...';

  @override
  String get transfer_tap_receive_or_send => 'Toque em Receber ou Enviar';

  @override
  String transfer_devices_detected(Object count) {
    return 'Dispositivos detetados ($count)';
  }

  @override
  String get transfer_device => 'Dispositivo';

  @override
  String get transfer_waiting_for_send_status => 'A aguardar o envio...';

  @override
  String get transfer_searching_devices_status => 'A procurar dispositivos...';

  @override
  String get transfer_receiving => 'A receber...';

  @override
  String get transfer_file_sent => 'Ficheiro enviado com sucesso!';

  @override
  String get transfer_preparing_file => 'A preparar o ficheiro...';

  @override
  String get transfer_imported_successfully =>
      'Cópia de segurança importada com sucesso!';

  @override
  String get transfer_finished => 'Transferência concluída';

  @override
  String get transfer_backup_installed =>
      'A cópia de segurança foi instalada com sucesso neste dispositivo.';

  @override
  String get transfer_receiving_status => 'A receber';

  @override
  String get transfer_stopped => 'Transferência parada';

  @override
  String get predication_choose_existing_contact =>
      'Escolher contacto existente';

  @override
  String get predication_new_contact => 'Novo contacto';

  @override
  String get predication_bible_studies => 'Estudos bíblicos';

  @override
  String get predication_no_bible_studies => 'Sem estudos bíblicos';

  @override
  String get predication_no_sessions_recorded => 'Nenhuma sessão registada';

  @override
  String get predication_last_study => 'Último estudo:';

  @override
  String get predication_next_study => 'Próximo estudo:';

  @override
  String get predication_edit_session => 'Editar sessão';

  @override
  String get predication_add_session_manually => 'Adicionar sessão manualmente';

  @override
  String get predication_date_and_time => 'Data e hora';

  @override
  String get predication_no_session => 'Nenhuma sessão';

  @override
  String get predication_new_visits => 'Novas visitas';

  @override
  String get predication_no_visits => 'Nenhuma visita';

  @override
  String get predication_no_visits_recorded => 'Nenhuma visita registada';

  @override
  String get predication_edit_visit => 'Editar visita';

  @override
  String get predication_add_visit_manually => 'Adicionar visita manualmente';

  @override
  String get predication_choose_contact => 'Escolher contacto';

  @override
  String get predication_no_contact_found => 'Nenhum contacto encontrado.';

  @override
  String get predication_search_name => 'Pesquisar nome';

  @override
  String get predication_future_statuses => 'ESTADOS FUTUROS';

  @override
  String get predication_auxiliary_pioneer => 'Pioneiro Auxiliar';

  @override
  String get predication_permanent_pioneer => 'Pioneiro Regular';

  @override
  String get predication_special_pioneer => 'Pioneiro Especial';

  @override
  String get predication_start_month => 'Mês de início';

  @override
  String get predication_keep_status => 'Manter o estatuto nos meses seguintes';

  @override
  String get predication_calculate_prorata => 'Calcular proporcionalmente';

  @override
  String get predication_no_service_scheduled =>
      'Nenhum serviço agendado de momento.';

  @override
  String get predication_no_visits_in_progress => 'Nenhuma visita em curso';

  @override
  String get predication_service_year => 'ANO DE SERVIÇO';

  @override
  String get predication_cancel_service => 'Cancelar este serviço';

  @override
  String get predication_add_or_edit_territories =>
      'Adicionar ou editar os meus territórios';

  @override
  String get predication_territories => 'Territórios';

  @override
  String get predication_no_territory_created => 'Nenhum território criado';

  @override
  String get predication_letters_and_qr => 'Cartas e QR';

  @override
  String get predication_no_letters_created => 'Nenhuma carta criada';

  @override
  String get predication_delete_letter_qr_title =>
      'Eliminar esta carta ou código QR?';

  @override
  String predication_delete_letter_qr_content(
    Object firstName,
    Object lastName,
  ) {
    return 'A carta ou código QR com $firstName $lastName e todas as suas sessões serão eliminados. Esta ação é irreversível.';
  }

  @override
  String get predication_choose_publication => 'Escolher uma publicação';

  @override
  String get predication_document_chapter => 'Documento / capítulo';

  @override
  String get predication_activity_title => 'Atividades de pregação';

  @override
  String get predication_no_activity_today => 'Nenhuma atividade hoje';

  @override
  String get predication_no_period_today =>
      'Nenhum período registado para este dia.';

  @override
  String get predication_select_student_hint => 'Selecionar estudante...';

  @override
  String get predication_no_student_selected => 'Nenhum estudante selecionado';

  @override
  String get predication_companions_uppercase => 'COMPANHEIROS DE PREGAÇÃO';

  @override
  String get predication_add_companion => 'Adicionar companheiro...';

  @override
  String get predication_no_companion_selected =>
      'Nenhum companheiro selecionado';

  @override
  String get predication_notes_remarks => 'Notas / Observações';

  @override
  String get transfer_local_between_devices =>
      'Transferir localmente entre dispositivos';

  @override
  String get playlist_no_downloaded_items =>
      'Nenhum item descarregado nesta lista de reprodução.';

  @override
  String get predication_select_student => 'Selecionar um estudante';

  @override
  String get predication_no_student_found => 'Nenhum estudante encontrado';

  @override
  String get predication_select_people => 'Selecionar pessoas';

  @override
  String get predication_add_from_contacts =>
      'Adicionar a partir dos meus contactos';

  @override
  String get predication_no_person_found => 'Nenhuma pessoa encontrada';

  @override
  String predication_bible_study_with(Object name) {
    return 'Estudo bíblico com: $name';
  }

  @override
  String get predication_bible_study_with_prefix => 'Estudo bíblico com';

  @override
  String get predication_preaching_with => 'Pregação com';

  @override
  String get predication_activity_comments =>
      'Comentários ou notas de pregação';

  @override
  String get predication_edit_activity => 'Editar atividade';

  @override
  String get predication_new_activity => 'Nova atividade';

  @override
  String get predication_activity_date => 'Data da atividade';

  @override
  String get predication_ministry_time => 'TEMPO NO MINISTÉRIO';

  @override
  String get predication_bible_studies_given => 'Estudos bíblicos dados';

  @override
  String get predication_duration_minutes => 'Duração (minutos)';

  @override
  String get predication_notes_optional => 'Notas (opcional)';

  @override
  String get predication_visit_notes_hint =>
      'Notas (assunto abordado, sentimento...)';

  @override
  String get predication_delete_session_title => 'Eliminar esta sessão?';

  @override
  String get predication_delete_session_content =>
      'Esta ação eliminará esta sessão para este estudante. Esta ação é irreversível.';

  @override
  String get predication_delete_bible_study_title =>
      'Eliminar este estudo bíblico?';

  @override
  String predication_delete_bible_study_with_name_content(Object name) {
    return 'O estudo com $name e todas as suas sessões serão permanentemente eliminados.';
  }

  @override
  String predication_delete_bible_study_content(
    Object firstName,
    Object lastName,
  ) {
    return 'O estudo bíblico com $firstName $lastName e todas as suas sessões serão eliminados. Esta ação é irreversível.';
  }

  @override
  String get predication_delete_visit_title => 'Eliminar esta visita?';

  @override
  String get predication_delete_visit_file_title =>
      'Eliminar este registo de visita?';

  @override
  String predication_delete_visit_file_with_name_content(Object name) {
    return 'O registo de $name e todo o seu histórico serão permanentemente eliminados.';
  }

  @override
  String predication_delete_visit_content(Object firstName, Object lastName) {
    return 'O registo de $firstName $lastName e todo o seu histórico serão eliminados.';
  }

  @override
  String predication_last_visit(Object count, Object date) {
    return 'Última visita: $date ($count)';
  }

  @override
  String predication_sessions_total_one(Object duration) {
    return 'Total: $duration em 1 sessão';
  }

  @override
  String predication_sessions_total_other(Object count, Object duration) {
    return 'Total: $duration em $count sessões';
  }

  @override
  String predication_marker_paragraph(Object number) {
    return 'Parágrafo $number';
  }

  @override
  String predication_marker_verse(Object number) {
    return 'Versículo $number';
  }

  @override
  String predication_marker_paragraphs_range(Object end, Object start) {
    return 'Parágrafos $start a $end';
  }

  @override
  String predication_marker_verses_range(Object end, Object start) {
    return 'Versículos $start a $end';
  }

  @override
  String predication_marker_todo(Object marker) {
    return 'A fazer: $marker';
  }

  @override
  String get predication_publication => 'Publicação';

  @override
  String get predication_publication_not_downloaded =>
      'Esta publicação não foi descarregada ou não contém nenhum documento.';

  @override
  String predication_start_date_label(Object date) {
    return 'Início: $date';
  }

  @override
  String predication_goal_remaining(Object remaining, Object target) {
    return 'Objetivo: $target — falta $remaining';
  }

  @override
  String predication_monthly_goal_remaining(Object remaining, Object target) {
    return 'Objetivo do mês: $target — falta $remaining';
  }

  @override
  String predication_annual_goal_remaining(Object remaining, Object target) {
    return 'Objetivo anual: $target — falta $remaining';
  }

  @override
  String get predication_people_to_revisit_count_one =>
      '1 pessoa para revisitar';

  @override
  String predication_people_to_revisit_count_other(Object count) {
    return '$count pessoas para revisitar';
  }

  @override
  String get predication_active_bible_studies_count_one =>
      '1 estudo bíblico ativo';

  @override
  String predication_active_bible_studies_count_other(Object count) {
    return '$count estudos bíblicos ativos';
  }

  @override
  String get predication_status => 'Estado';

  @override
  String get predication_this_month => 'Este mês';

  @override
  String get predication_no_hours_goal =>
      'Nenhum objetivo de horas para este estado.';

  @override
  String get predication_goal => 'Objetivo';

  @override
  String get predication_achieved => 'Alcançado';

  @override
  String get predication_exceeded => 'Excedido';

  @override
  String get predication_remaining_for_me => 'Falta-me';

  @override
  String get predication_days_left => 'Dias restantes';

  @override
  String get predication_per_day => 'A fazer por dia';

  @override
  String get predication_per_month => 'A fazer por mês';

  @override
  String get predication_no_name => 'Sem nome';

  @override
  String get predication_outing_count_one => '1 saída';

  @override
  String predication_outing_count_other(Object count) {
    return '$count saídas';
  }

  @override
  String predication_last_outing_suffix(Object date) {
    return ' · última: $date';
  }

  @override
  String get predication_delete_activity_title => 'Eliminar esta atividade?';

  @override
  String get predication_delete_activity_content =>
      'Esta ação eliminará esta atividade. Esta ação é irreversível.';

  @override
  String predication_month_total(Object month, Object total) {
    return '$month - Total: $total';
  }

  @override
  String get predication_week_short => 'Sem.';

  @override
  String predication_total_value(Object value) {
    return 'Total: $value';
  }

  @override
  String predication_entry_summary(Object credit, Object preaching) {
    return 'Predicação: $preaching | Crédito: $credit';
  }

  @override
  String predication_period_title(Object hours, Object number) {
    return 'Período $number: $hours';
  }

  @override
  String predication_credit_line(Object credit) {
    return 'Crédito: $credit';
  }

  @override
  String predication_credit_line_with_notes(Object credit, Object notes) {
    return 'Crédito: $credit | Notas: $notes';
  }

  @override
  String get predication_start_time => 'Hora de início';

  @override
  String get predication_start_time_optional_uppercase =>
      'HORA DE INÍCIO (OPCIONAL)';

  @override
  String get predication_all_day => 'Todo o dia';

  @override
  String get predication_remove_time => 'Remover hora';

  @override
  String get predication_preaching_time_uppercase => 'TEMPO DE PREDICAÇÃO';

  @override
  String get predication_hours => 'Horas';

  @override
  String get predication_minutes_short => 'Min';

  @override
  String get predication_credit_uppercase => 'CRÉDITO DE HORAS';

  @override
  String get predication_credit_hours => 'Crédito (h)';

  @override
  String get predication_credit_minutes => 'Crédito (min)';

  @override
  String get predication_unknown => 'Desconhecido';

  @override
  String predication_create_named(Object name) {
    return 'Criar « $name »';
  }

  @override
  String get people_search_contact => 'Pesquisar contacto';

  @override
  String get people_import_contacts => 'Importar contactos';

  @override
  String get people_import_from_contacts => 'Importar dos meus contactos';

  @override
  String get people_edit_contact => 'Editar contacto';

  @override
  String get people_no_contact_matches =>
      'Nenhum contacto corresponde a esta pesquisa.';

  @override
  String get people_new_manual_contact => 'Novo contacto manual';

  @override
  String get people_search_name_hint => 'Pesquisar nome...';

  @override
  String get people_last_name => 'Apelido';

  @override
  String get people_phone => 'Telefone';

  @override
  String get people_email_optional => 'E-mail (opcional)';

  @override
  String get people_address_optional => 'Morada (opcional)';

  @override
  String get people_linked_contact => 'Contacto associado ✓';

  @override
  String get debug_page_title => 'Página de depuração';

  @override
  String get debug_databases => 'BASES DE DADOS';

  @override
  String get debug_detach_databases => 'Desassociar todas as bases de dados';

  @override
  String get debug_delete_catalog_mediator => 'Eliminar Catalog e Mediator';

  @override
  String get debug_logs_diagnostics => 'REGISTOS E DIAGNÓSTICO';

  @override
  String get debug_send_log_file => 'Enviar ficheiro de registos';

  @override
  String get debug_share_log_description =>
      'Partilhar ou enviar registos da aplicação';

  @override
  String get debug_copy_logs => 'Copiar registos';

  @override
  String get debug_copy_log_description =>
      'Copiar texto de registos para a área de transferência';

  @override
  String get debug_backup_drive => 'CÓPIA DE SEGURANÇA E DRIVE';

  @override
  String get debug_export_backup_description =>
      'Gerar e exportar o ficheiro de cópia de segurança do utilizador';

  @override
  String get debug_sync_drive => 'Sincronizar / Colocar no Drive';

  @override
  String get debug_send_backup_cloud =>
      'Enviar cópia de segurança diretamente para a Cloud';

  @override
  String get debug_databases_detached =>
      'Todas as bases de dados foram desassociadas e fechadas.';

  @override
  String get debug_databases_deleted =>
      'Bases de dados Catalog e Mediator eliminadas com sucesso!';

  @override
  String get debug_logs_copied =>
      'Registos copiados para a área de transferência.';

  @override
  String get person_status_bible_student => 'Estudante da Bíblia';

  @override
  String get person_status_unbaptized_publisher => 'Publicador não batizado';

  @override
  String get person_status_baptized_publisher => 'Publicador batizado';

  @override
  String person_status_other(Object statusType) {
    return 'Estado #$statusType';
  }

  @override
  String get person_role_ministerial_servant => 'Servo ministerial';

  @override
  String get person_role_elder => 'Ancião';

  @override
  String person_role_other(Object roleType) {
    return 'Cargo #$roleType';
  }

  @override
  String person_period_from_to(Object end, Object start) {
    return 'De $start a $end';
  }

  @override
  String person_period_since(Object date) {
    return 'Desde $date';
  }

  @override
  String person_period_until(Object date) {
    return 'Até $date';
  }

  @override
  String get person_dates_not_provided => 'Datas não fornecidas';

  @override
  String get person_edit_role => 'Editar cargo';

  @override
  String get person_edit_status => 'Editar estado';

  @override
  String get person_add_role => 'Adicionar cargo';

  @override
  String get person_add_status => 'Adicionar estado';

  @override
  String get person_start_date => 'Data de início';

  @override
  String get person_end_date => 'Data de fim';

  @override
  String get person_leave_empty_hint => 'Deixe vazio se não souber a data.';

  @override
  String get person_delete_role_title => 'Eliminar este cargo?';

  @override
  String get person_delete_status_title => 'Eliminar este estado?';

  @override
  String get person_delete_contact_title => 'Eliminar este contacto?';

  @override
  String get person_delete_contact_content =>
      'Esta ação é irreversível (estudos bíblicos e visitas associados permanecerão, mas deixarão de estar ligados a alguém).';

  @override
  String get person_call => 'Ligar';

  @override
  String get person_message => 'Mensagem';

  @override
  String get person_contact_details => 'Detalhes de contacto';

  @override
  String get person_congregation => 'Congregação';

  @override
  String get congregations_none => 'Nenhuma congregação local';

  @override
  String get person_no_congregation => 'Nenhuma congregação';

  @override
  String get person_preaching_together => 'Predicação conjunta';

  @override
  String get person_no_outings_together => 'Nenhuma saída em conjunto';

  @override
  String get person_add_as_companion_hint =>
      'Adiciona esta pessoa como companheiro no teu relatório';

  @override
  String get person_hours_together_outings_one =>
      'predicado em conjunto • 1 saída';

  @override
  String person_hours_together_outings_other(Object count) {
    return 'predicado em conjunto • $count saídas';
  }

  @override
  String get person_statuses => 'Estados';

  @override
  String get person_no_status => 'Nenhum estado';

  @override
  String get person_roles => 'Cargos';

  @override
  String get person_no_role => 'Nenhum cargo';

  @override
  String get person_end_today => 'Terminar hoje';

  @override
  String get profile_title => 'O meu Perfil';

  @override
  String get profile_myself => 'Eu';

  @override
  String get profile_prompt =>
      'Clique abaixo para preencher as suas informações';

  @override
  String get profile_birth_date => 'Data de Nascimento';

  @override
  String get profile_baptism_date => 'Data de Batismo';

  @override
  String get profile_not_provided => 'Não fornecido';

  @override
  String get profile_notes => 'Observações / Notas';

  @override
  String get profile_email => 'E-mail';

  @override
  String get profile_address => 'Morada';

  @override
  String profile_baptism_info(Object date) {
    return 'Batismo: $date';
  }

  @override
  String get action_default_uppercase => 'PREDEFINIDO';

  @override
  String get settings_choose_display => 'Escolher ecrã de visualização';

  @override
  String get settings_open_source_licenses_description =>
      'Mostrar licenças de código aberto dos suplementos da aplicação';

  @override
  String get settings_log_file => 'Ficheiro de registo';

  @override
  String get settings_log_file_subtitle => 'Enviar ficheiro de registo';

  @override
  String get settings_webview_fast_subtitle =>
      'Usa o WebView Fast para melhorar o desempenho do WebView, mas pode causar problemas de velocidade na aplicação.';

  @override
  String get settings_display_default_name => 'Ecrã';

  @override
  String get settings_display_selected => 'Selecionado';

  @override
  String get settings_cloud_send_delta => 'Enviar o meu delta (Drive)';

  @override
  String get settings_cloud_receive_deltas => 'Recuperar deltas (Drive)';

  @override
  String get settings_import_delta_file => 'Importar delta (ficheiro)';

  @override
  String get settings_export_delta_file => 'Exportar o meu delta (ficheiro)';

  @override
  String get settings_userdata_export_to_jw_library =>
      'Exportar para JW Library';

  @override
  String get settings_notifications_preaching_report =>
      'Relatório de predicação';

  @override
  String settings_notifications_preaching_report_subtitle(Object hour) {
    return 'No 1º de cada mês, $hour';
  }

  @override
  String get notification_daily_text_title => 'Texto Diário';

  @override
  String get notification_read_text => 'Ler o texto';

  @override
  String get notification_read_bible => 'Ler a Bíblia';

  @override
  String get notification_daily_text_body =>
      'Clique aqui para ler o texto diário';

  @override
  String get notification_bible_reading_title => 'Leitura da Bíblia';

  @override
  String get notification_bible_reading_body =>
      'Clique aqui para abrir a Bíblia';

  @override
  String get notification_downloads_channel => 'Transferências';

  @override
  String get notification_download_progress_description =>
      'Notificações de transferência com progresso';

  @override
  String get notification_downloads_complete_channel =>
      'Transferências concluídas';

  @override
  String get notification_download_complete_description =>
      'Notificações de conclusão de transferência';

  @override
  String get cloud_update_from_cloud => 'Atualizar a partir da cloud';

  @override
  String get cloud_less_recent_warning =>
      'A cloud é menos recente do que o seu dispositivo.';

  @override
  String get cloud_this_device => 'Este dispositivo';

  @override
  String get cloud_importing_backup =>
      'A importar cópia de segurança do Google Drive';

  @override
  String get cloud_sync_success => 'Sincronização bem-sucedida!';

  @override
  String get action_save_backup => 'Guardar cópia de segurança';

  @override
  String get releases_all_versions => 'Todas as versões';

  @override
  String get releases_title => 'Atualizações da aplicação';

  @override
  String get releases_filter_version => 'Filtrar por versão:';

  @override
  String get label_commentary => 'Comentários';

  @override
  String get label_medias => 'Mídia';

  @override
  String get label_guide => 'Guia de pesquisa';

  @override
  String get label_footnotes => 'Notas de rodapé';

  @override
  String get label_versions => 'Versões da Bíblia';

  @override
  String get predication_stats_title => 'Estatísticas';

  @override
  String get predication_program_tab => 'PROGRAMAR';

  @override
  String get predication_status_stop_service => 'Publicador (Parar o serviço)';

  @override
  String get predication_hours_goal => 'Objetivo de horas';

  @override
  String get predication_goal_15h => '15 horas';

  @override
  String get predication_goal_30h => '30 horas';

  @override
  String get predication_until_further_notice => 'Até nova ordem';

  @override
  String get predication_proportional_adjustment =>
      'Ajustar horas para o ano corrente';

  @override
  String get predication_full_year_600h => 'Ano completo (600h)';

  @override
  String get predication_goal_monthly => 'Objetivo mensal';

  @override
  String get predication_goal_annual => 'Objetivo anual';

  @override
  String get predication_goal_reached => 'Objetivo alcançado, parabéns!';

  @override
  String get predication_goal_annual_reached =>
      'Objetivo anual alcançado, parabéns!';

  @override
  String predication_service_year_title(Object end, Object start) {
    return 'Ano de serviço $start-$end';
  }

  @override
  String get predication_total_preaching_credit => 'Total (pregação + crédito)';

  @override
  String get predication_monthly_average => 'Média mensal';

  @override
  String get predication_outing_average => 'Média por saída';

  @override
  String get predication_outings_count => 'Saídas';

  @override
  String get predication_preaching_days_count => 'Dias de pregação';

  @override
  String get predication_annual_projection => 'Projeção anual';

  @override
  String get predication_required_monthly_average => 'Média mensal necessária';

  @override
  String get predication_monthly_hours_title => 'Horas por mês';

  @override
  String get predication_companions_tab_year => 'Ano';

  @override
  String get predication_companions_tab_total => 'Total';

  @override
  String get predication_no_companions_recorded =>
      'Nenhuma pregação com um companheiro registada.';

  @override
  String get predication_companions_title => 'Com quem preguei';

  @override
  String get predication_bible_studies_and_visits_title =>
      'Estudos bíblicos e revisitas';

  @override
  String get predication_active_bible_studies => 'Estudos bíblicos ativos';

  @override
  String get predication_people_to_revisit => 'Pessoas a revisitar';

  @override
  String get predication_study_hours_annual => 'Horas com um estudante (ano)';

  @override
  String get predication_stats_menu_title => 'Estatísticas';

  @override
  String get predication_stats_menu_subtitle =>
      'Horas, médias, companheiros de pregação';

  @override
  String get predication_territories_menu_title => 'Territórios';

  @override
  String get predication_letters_menu_title => 'Cartas e QR';

  @override
  String get predication_letters_menu_subtitle =>
      'Pregação por carta e links JW.ORG';

  @override
  String get predication_forebears_menu_title => 'Forebears';

  @override
  String chronometer_lap(Object number) {
    return 'Volta $number';
  }

  @override
  String get chronometer_lap_button => 'Volta';

  @override
  String get chronometer_start => 'Iniciar';

  @override
  String get attendants_title => 'Assistência à reunião';

  @override
  String get attendants_count_label => 'Número de presentes';

  @override
  String get action_attendants => 'Indicadores';

  @override
  String get workship_no_program_convention =>
      'Sem programa para o Congresso Regional';

  @override
  String get workship_no_program_circuit_br =>
      'Sem programa para a Assembleia de Circuito com representante da filial';

  @override
  String get workship_no_program_circuit_co =>
      'Sem programa para a Assembleia de Circuito com o superintendente de circuito';

  @override
  String get people_sort_and_filter => 'Ordenar e filtrar';

  @override
  String get people_sort_name => 'Nome';

  @override
  String get people_congregation => 'Congregação';

  @override
  String get people_status => 'Status';

  @override
  String get people_role => 'Função';

  @override
  String get people_sort_status_pioneers_first => 'Status (pioneiros primeiro)';

  @override
  String get people_sort_role_elders_first =>
      'Função (anciãos, servos ministeriais…)';

  @override
  String get people_all_congregations => 'Todas as congregações';

  @override
  String get people_all_statuses => 'Todos os status';

  @override
  String get people_all_pioneers => 'Todos os pioneiros';

  @override
  String get people_all_roles => 'Todas as funções';

  @override
  String get people_pioneers => 'Pioneiros';

  @override
  String get people_no_congregation => 'Sem congregação';

  @override
  String get people_no_status => 'Sem status';

  @override
  String get people_no_role => 'Sem função';

  @override
  String get people_with_role => 'Com função';

  @override
  String get people_delete_contact => 'Excluir contato';

  @override
  String people_delete_contact_confirm(Object name) {
    return 'Tem certeza de que deseja excluir $name?';
  }

  @override
  String get people_contact_deleted => 'Contato excluído.';

  @override
  String get people_delete_multiple => 'Exclusão múltipla';

  @override
  String people_delete_multiple_confirm(Object count) {
    return 'Deseja excluir estes $count contato(s) selecionado(s)?';
  }

  @override
  String people_contacts_deleted(Object count) {
    return '$count contato(s) excluído(s).';
  }

  @override
  String people_congregation_of_contacts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Congregação dos $count contatos',
      one: 'Congregação do contato',
    );
    return '$_temp0';
  }

  @override
  String people_contacts_imported(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatos importados.',
      one: '1 contato importado.',
    );
    return '$_temp0';
  }

  @override
  String people_selected_count(Object count) {
    return '$count selecionado(s)';
  }

  @override
  String get people_no_contact_matches_filters =>
      'Nenhum contato corresponde a esses filtros.';

  @override
  String get people_empty_list =>
      'Nenhum contato. Adicione um irmão ou irmã manualmente,\nou importe-os dos contatos do seu telefone.';

  @override
  String get pdf_import_title => 'Import PDF';

  @override
  String get pdf_import_replace_title => 'Replace PDF';

  @override
  String get pdf_import_label_title => 'Title';

  @override
  String get pdf_import_label_language => 'Language';

  @override
  String get pdf_import_label_category => 'Category';

  @override
  String get pdf_import_label_subcategory => 'Subcategory';

  @override
  String get pdf_import_subcategory_none => 'None';

  @override
  String get pdf_import_label_year => 'Year';

  @override
  String get pdf_import_year_helper => 'Used for sorting by year';

  @override
  String get pdf_import_choose_language => 'Choose a language';

  @override
  String get pdf_import_error => 'Error importing PDF';

  @override
  String get pdf_file_not_found => 'PDF file not found';

  @override
  String get pdf_delete_title => 'Delete PDF';

  @override
  String pdf_delete_confirm(Object title) {
    return 'Do you want to delete \"$title\"?';
  }

  @override
  String get note_editor_bold => 'Negrito';

  @override
  String get note_editor_italic => 'Itálico';

  @override
  String get note_editor_underline => 'Sublinhado';

  @override
  String get note_editor_spell => 'Verificação ortográfica';

  @override
  String get note_editor_color => 'Cor do texto';

  @override
  String get note_editor_default_color => 'Cor padrão';

  @override
  String get note_editor_left => 'Alinhar à esquerda';

  @override
  String get note_editor_center => 'Centralizar';

  @override
  String get note_editor_right => 'Alinhar à direita';

  @override
  String get note_editor_ul => 'Lista com marcadores';

  @override
  String get note_editor_ol => 'Lista numerada';

  @override
  String get note_editor_checklist => 'Lista de verificação';

  @override
  String get note_editor_quote => 'Citação';

  @override
  String get note_editor_undo => 'Desfazer';

  @override
  String get note_editor_redo => 'Refazer';

  @override
  String get note_editor_caps => 'Maiúsculas (Aa → AA → aa)';

  @override
  String get note_editor_clear => 'Limpar formatação';

  @override
  String get note_editor_outdent => 'Diminuir recuo';

  @override
  String get note_editor_indent => 'Aumentar recuo';

  @override
  String get note_editor_link => 'Link';

  @override
  String get note_editor_link_url => 'Endereço do link (https://…)';

  @override
  String get note_editor_remove_link => 'Remover link';

  @override
  String get note_editor_unlink => 'Desvincular';

  @override
  String get note_editor_article => 'Inserir documento';

  @override
  String get note_editor_publication => 'Inserir publicação';

  @override
  String get note_editor_media => 'Inserir vídeo ou áudio';

  @override
  String get note_editor_image => 'Imagem';

  @override
  String get note_editor_grid => 'Tabela';

  @override
  String get note_editor_columns => 'Colunas';

  @override
  String get note_editor_rows => 'Linhas';

  @override
  String get note_editor_insert => 'Inserir';

  @override
  String get note_editor_date => 'Data';

  @override
  String get note_editor_today => 'Hoje';

  @override
  String get note_editor_icon => 'Inserir ícone';

  @override
  String get note_editor_icon_name => 'Nome do ícone (ex.: puzzle-pieces)';

  @override
  String get note_editor_icon_none => 'Nenhum ícone';

  @override
  String get dialog_identification_title => 'Identificação';

  @override
  String get dialog_identification_desc =>
      'Esta identificação permite que encontres o teu feedback noutro dispositivo.';

  @override
  String get dialog_identification_error_fields =>
      'Por favor, preencha o nome próprio, o apelido e a data de nascimento.';

  @override
  String get dialog_identification_error_save =>
      'Não foi possível guardar o perfil. Verifica a tua ligação e tenta novamente.';

  @override
  String get delta_apply_title_one => 'Aplicar o delta';

  @override
  String delta_apply_title_many(Object count) {
    return 'Aplicar $count deltas';
  }

  @override
  String get delta_device_default => 'Dispositivo';

  @override
  String get delta_full_label => '(completo)';

  @override
  String get delta_conflict_title => 'Em caso de conflito:';

  @override
  String get delta_conflict_newest => 'Manter o mais recente';

  @override
  String get delta_conflict_mine => 'Manter a minha versão';

  @override
  String get delta_conflict_theirs => 'Usar a versão recebida';

  @override
  String get delta_apply_button => 'APLICAR';

  @override
  String get delta_applying => 'A aplicar alterações…';

  @override
  String get delta_applied_title => 'Delta aplicado';

  @override
  String get delta_error_apply => 'Não foi possível aplicar o delta';

  @override
  String get pitch_plus_2 => '+2 meios-tons acima';

  @override
  String get pitch_plus_1 => '+1 meio-tom acima';

  @override
  String get pitch_normal => 'Tom normal';

  @override
  String get pitch_minus_1 => '-1 meio-tom abaixo';

  @override
  String get pitch_minus_2 => '-2 meios-tons abaixo';

  @override
  String get territory_delete_confirm_title => 'Eliminar este território?';

  @override
  String get territory_delete_confirm_message =>
      'Este território será eliminado. Esta ação é irreversível.';

  @override
  String get html_editor_title => 'Editor HTML';

  @override
  String get html_editor_placeholder => 'Edita o HTML aqui';

  @override
  String get rear_display_tooltip => 'Mostrar no ecrã traseiro';

  @override
  String get rear_display_sent => 'Enviado para o ecrã traseiro';

  @override
  String get rear_display_test_title => 'Testar o ecrã traseiro';

  @override
  String get rear_display_test_subtitle => 'Mostrar o relógio no ecrã traseiro';

  @override
  String get rear_display_clock_shown => 'Relógio mostrado no ecrã traseiro';

  @override
  String get congregation_optional => 'Congregação (opcional)';

  @override
  String get congregation_none => 'Nenhuma';

  @override
  String get attribution_no_studies =>
      'Nenhum estudo/visita em curso de momento.';

  @override
  String get congregation_not_found => 'Nenhuma congregação encontrada';

  @override
  String get bible_chapters_unavailable => 'Capítulos não disponíveis.';

  @override
  String get feedback_priority_label => 'Prioridade';

  @override
  String get error_generic => 'Erro';

  @override
  String get error_loading => 'Erro ao carregar';

  @override
  String get no_results => 'Sem resultados';

  @override
  String no_definition_found(Object query) {
    return 'Nenhuma definição encontrada para «$query».';
  }

  @override
  String no_wikipedia_found(Object query) {
    return 'Nenhum artigo da Wikipédia encontrado para «$query».';
  }

  @override
  String publication_filename(Object name) {
    return 'Nome do ficheiro: $name';
  }

  @override
  String publication_filesize(Object size) {
    return 'Tamanho: $size';
  }

  @override
  String publication_fileformat(Object format) {
    return 'Formato(s): $format';
  }

  @override
  String get widget_publication => 'Publicação';

  @override
  String get widget_publication_desc => 'Exibe uma publicação na tela inicial';

  @override
  String get widget_daily_text => 'Texto diário';

  @override
  String get widget_daily_text_desc => 'O texto diário com o versículo bíblico';

  @override
  String get widget_meeting => 'Reuniões';

  @override
  String get widget_meeting_desc => 'Próxima reunião e contagem regressiva';

  @override
  String get widget_meeting_next => 'Próxima reunião';

  @override
  String get widget_meeting_midweek => 'Reunião do meio de semana';

  @override
  String get widget_meeting_weekend => 'Reunião do fim de semana';

  @override
  String widget_meeting_countdown(Object days) {
    return 'Em $days dia(s)';
  }

  @override
  String get widget_meeting_today => 'Hoje';

  @override
  String get widget_visits_desc =>
      'Les personnes à revoir et leur dernière visite';

  @override
  String get widget_studies_desc => 'Vos cours bibliques en cours';

  @override
  String get widget_reading_desc => 'Seu progresso na leitura da Bíblia';

  @override
  String get widget_ministry => 'Ministério';

  @override
  String get widget_ministry_desc => 'Suas estatísticas do ministério';

  @override
  String get widget_ministry_hours => 'horas';

  @override
  String get widget_ministry_studies => 'estudos';

  @override
  String get widget_ministry_add_time => '+ Adicionar tempo';

  @override
  String get widget_memorial => 'Comemoração';

  @override
  String get widget_memorial_desc => 'Contagem regressiva para a Comemoração';

  @override
  String widget_memorial_countdown(Object days) {
    return 'Em $days dia(s)';
  }

  @override
  String get widget_memorial_today => 'É hoje!';

  @override
  String get widget_yeartext => 'Texto do ano';

  @override
  String get widget_yeartext_desc => 'O texto do ano atual';

  @override
  String get widget_quick_open => 'Acesso rápido';

  @override
  String get widget_quick_open_desc => 'Acesso rápido às principais funções';

  @override
  String get widget_quick_bible => 'Bíblia';

  @override
  String get widget_quick_meetings => 'Reuniões';

  @override
  String get widget_quick_media => 'Mídia';

  @override
  String get widget_quick_search => 'Pesquisar';

  @override
  String get widget_add_to_home => 'Adicionar à tela inicial';

  @override
  String get widget_loading => 'Carregando...';

  @override
  String get widget_page_title => 'Widgets';

  @override
  String get widget_settings_subtitle =>
      'Texto diário, reuniões, versículo, Comemoração…';

  @override
  String get widget_help_manual =>
      'Você também pode manter pressionada a tela inicial e depois tocar em \"Widgets\".';

  @override
  String get widget_unsupported =>
      'Os widgets só estão disponíveis em dispositivos móveis.';

  @override
  String get widget_pin_failed => 'Não foi possível adicionar o widget.';

  @override
  String get widget_memorial_unknown => 'Data ainda não anunciada';

  @override
  String get widget_meeting_none => 'Nenhuma reunião agendada';

  @override
  String get widget_meeting_none_hint =>
      'Adicione sua congregação na aba Reuniões';

  @override
  String get widget_reading_none => 'Baixe a apostila da reunião';

  @override
  String get widget_yeartext_none => 'Texto do ano indisponível';

  @override
  String get label_hebrew_scriptures => 'Écritures hébraïques';

  @override
  String get label_greek_scriptures => 'Écritures grecques chrétiennes';

  @override
  String get message_jwpub_unofficial_signature_title =>
      'Publication non officielle';

  @override
  String get message_jwpub_unofficial_signature_no_signature =>
      'Cette publication n\'a pas pu être vérifiée comme provenant officiellement de JW. Voulez-vous quand même l\'importer ?';

  @override
  String get message_jwpub_unofficial_signature_invalid =>
      'Cette publication n\'est pas reconnue comme officielle : elle a peut-être été modifiée depuis sa publication d\'origine. Voulez-vous quand même l\'importer ?';

  @override
  String everary_delete_confirm(String name) {
    return 'Delete “$name”? This cannot be undone.';
  }

  @override
  String get everary_field_required => 'Required field';

  @override
  String get everary_save_uppercase => 'SAVE';

  @override
  String get everary_save => 'Save';

  @override
  String get terr_new => 'New territory';

  @override
  String get terr_edit => 'Edit territory';

  @override
  String get terr_number => 'Number';

  @override
  String get terr_name => 'Name or area';

  @override
  String get terr_notes => 'Notes';

  @override
  String get terr_available => 'Available';

  @override
  String terr_out(String date) {
    return 'Checked out since $date';
  }

  @override
  String terr_due(String date) {
    return 'Due $date';
  }

  @override
  String get terr_assignee => 'Assigned to';

  @override
  String get terr_checkout => 'Check out';

  @override
  String get terr_return => 'Mark as returned';

  @override
  String get terr_checkout_date => 'Check-out date';

  @override
  String get terr_due_date => 'Due date';

  @override
  String get terr_returned_date => 'Return date';

  @override
  String get terr_history => 'History';

  @override
  String terr_history_line(String name, String from, String to) {
    return '$name — $from to $to';
  }

  @override
  String terr_history_open(String name, String from) {
    return '$name — since $from';
  }

  @override
  String get terr_map => 'Map';

  @override
  String get terr_all_map => 'All territories map';

  @override
  String get terr_photo_add => 'Add a picture of the map';

  @override
  String get terr_photo_change => 'Change picture';

  @override
  String get terr_photo_remove => 'Remove picture';

  @override
  String get terr_addresses => 'Addresses';

  @override
  String get terr_no_address => 'No address';

  @override
  String get terr_address_new => 'New address';

  @override
  String get terr_address_edit => 'Edit address';

  @override
  String get terr_street => 'Address (number and street)';

  @override
  String get terr_householder => 'Householder name';

  @override
  String get terr_status => 'Status';

  @override
  String get terr_status_todo => 'To do';

  @override
  String get terr_status_absent => 'Not at home';

  @override
  String get terr_status_done => 'Visited';

  @override
  String get terr_status_revisit => 'Return visit';

  @override
  String get terr_status_no => 'Do not call';

  @override
  String terr_progress(String done, String total) {
    return '$done / $total addresses done';
  }

  @override
  String get terr_count_one => '1 address';

  @override
  String terr_count_other(String count) {
    return '$count addresses';
  }

  @override
  String get terr_reset => 'Reset statuses';

  @override
  String get terr_to_visit => 'Create a return visit';

  @override
  String get terr_visit_created => 'Return visit created';

  @override
  String get terr_directions => 'Directions';

  @override
  String get terr_draw => 'Draw area';

  @override
  String get terr_draw_hint => 'Tap the map to place the area points';

  @override
  String get terr_draw_undo => 'Remove last point';

  @override
  String get terr_draw_clear => 'Clear area';

  @override
  String get terr_draw_save => 'Save area';

  @override
  String get terr_map_hint => 'Long press the map to add an address';

  @override
  String get terr_search_place => 'Search a place';

  @override
  String get terr_search_info =>
      'The search sends the typed text to OpenStreetMap.';

  @override
  String get terr_my_location => 'My location';

  @override
  String get terr_location_unavailable => 'Location unavailable';

  @override
  String get terr_not_found => 'Place not found';

  @override
  String get terr_place_on_map => 'Place on map';

  @override
  String get terr_tap_to_place => 'Tap the map where the address is';

  @override
  String get let_new => 'New letter';

  @override
  String get let_templates => 'Letter templates';

  @override
  String get let_template_new => 'New template';

  @override
  String get let_template_name => 'Template name';

  @override
  String get let_template_body => 'Template text';

  @override
  String get let_template_help =>
      'Variables: [name], [address], [date], [verse], [text], [link], [myname]';

  @override
  String get let_template_choose => 'Choose a template';

  @override
  String get let_blank => 'Blank letter';

  @override
  String get let_recipient => 'Recipient';

  @override
  String get let_address => 'Recipient address';

  @override
  String get let_subject => 'Subject';

  @override
  String get let_body => 'Letter';

  @override
  String get let_verse => 'Verse (e.g. John 3:16)';

  @override
  String get let_verse_insert => 'Insert verse text';

  @override
  String get let_verse_not_found => 'Verse not found';

  @override
  String get let_link => 'jw.org link';

  @override
  String get let_qr => 'QR code';

  @override
  String get let_qr_quick => 'Create a QR code';

  @override
  String get let_print => 'Print / PDF';

  @override
  String get let_share_pdf => 'Share as PDF';

  @override
  String get let_status_draft => 'Draft';

  @override
  String get let_status_sent => 'Sent';

  @override
  String get let_status_replied => 'Reply received';

  @override
  String get let_status_follow => 'To follow up';

  @override
  String get let_mark_sent => 'Mark as sent';

  @override
  String get let_mark_replied => 'Reply received';

  @override
  String get let_mark_follow => 'Follow up';

  @override
  String get let_mark_draft => 'Back to draft';

  @override
  String let_sent_on(String date) {
    return 'Sent $date';
  }

  @override
  String get let_all => 'All';

  @override
  String get let_scan_link => 'Scan to learn more';

  @override
  String get let_tpl_visit_name => 'First letter';

  @override
  String get let_tpl_visit_body =>
      'Hello [name],\n\nI am writing because I was not able to meet you at home. I wanted to share an encouraging thought from the Bible with you:\n\n[text] ([verse])\n\nYou will find answers to many questions at [link].\n\nKind regards,\n[myname]';

  @override
  String get let_tpl_comfort_name => 'Comfort';

  @override
  String get let_tpl_comfort_body =>
      'Hello [name],\n\nIn hard times everyone needs comfort. The Bible says:\n\n[text] ([verse])\n\nI hope these words will encourage you.\n\n[myname]';

  @override
  String get let_tpl_invite_name => 'Meeting invitation';

  @override
  String get let_tpl_invite_body =>
      'Hello [name],\n\nYou are warmly invited to attend our meetings. Admission is free and no collections are taken.\n\nLearn more: [link]\n\nSee you soon,\n[myname]';

  @override
  String get theme_label => 'Theme';

  @override
  String get theme_subtitle => 'App colors and style';

  @override
  String get theme_classic => 'Classic';

  @override
  String get theme_new => 'New design';

  @override
  String get theme_sepia => 'Sepia';

  @override
  String get theme_oled => 'OLED black';

  @override
  String get theme_midnight => 'Midnight blue';

  @override
  String get theme_forest => 'Forest';

  @override
  String get theme_rose => 'Dusty rose';

  @override
  String get theme_manage => 'Create and manage themes';

  @override
  String get theme_mine => 'My themes';

  @override
  String get theme_ready => 'Built-in themes';

  @override
  String get theme_new_custom => 'New theme';

  @override
  String get theme_edit => 'Edit theme';

  @override
  String get theme_name => 'Theme name';

  @override
  String get theme_base => 'Base style';

  @override
  String get theme_light_part => 'Light mode';

  @override
  String get theme_dark_part => 'Dark mode';

  @override
  String get theme_accent => 'Accent color';

  @override
  String get theme_background => 'Background';

  @override
  String get theme_surface => 'Cards and dialogs';

  @override
  String get theme_preview => 'Preview';

  @override
  String get theme_preview_text => 'Sample text to check the contrast.';

  @override
  String get theme_apply => 'Use this theme';

  @override
  String get theme_share => 'Export theme';

  @override
  String get theme_import => 'Import a theme';

  @override
  String get theme_import_error => 'This file is not an Everary theme';

  @override
  String get theme_duplicate => 'Duplicate';

  @override
  String get theme_reset_color => 'Original color';

  @override
  String get study_empty => 'Ainda não há estudo pessoal.';

  @override
  String get study_section => 'Personal study';

  @override
  String get rp_title => 'Reading plan';

  @override
  String get rp_subtitle => 'Read the Bible at your own pace';

  @override
  String get rp_new => 'New plan';

  @override
  String get rp_empty =>
      'No reading plan yet. Pick a program or create your own.';

  @override
  String get rp_canonical => 'The Bible in one year';

  @override
  String get rp_chrono => 'The Bible in one year, books in chronological order';

  @override
  String get rp_nt => 'Greek Scriptures in six months';

  @override
  String get rp_gospels => 'The Gospels in one month';

  @override
  String get rp_wisdom => 'Psalms and Proverbs in three months';

  @override
  String get rp_custom => 'Custom plan';

  @override
  String get rp_name => 'Plan name';

  @override
  String get rp_from_book => 'From book';

  @override
  String get rp_to_book => 'To book';

  @override
  String get rp_days => 'Number of days';

  @override
  String get rp_start => 'Start date';

  @override
  String get rp_today => 'Today’s reading';

  @override
  String rp_day(String n) {
    return 'Day $n';
  }

  @override
  String get rp_read => 'Read';

  @override
  String get rp_mark => 'Mark as read';

  @override
  String get rp_done => 'Plan completed, well done!';

  @override
  String rp_late(String n) {
    return '$n day(s) behind';
  }

  @override
  String rp_ahead(String n) {
    return '$n day(s) ahead';
  }

  @override
  String get rp_on_time => 'On track';

  @override
  String get rp_active => 'Active plan (notification)';

  @override
  String get rp_set_active => 'Use for the notification';

  @override
  String get rp_restart => 'Restart';

  @override
  String rp_progress(String done, String total) {
    return '$done of $total days';
  }

  @override
  String get rp_no_bible => 'Download a Bible first';

  @override
  String get mem_title => 'Memorization';

  @override
  String get mem_subtitle => 'Learn verses by heart';

  @override
  String get mem_empty => 'Add a verse to learn.';

  @override
  String get mem_add => 'Add a verse';

  @override
  String get mem_reference => 'Reference (e.g. John 3:16)';

  @override
  String get mem_bad_reference => 'Reference not recognized';

  @override
  String mem_review(String n) {
    return 'Review ($n)';
  }

  @override
  String get mem_review_all => 'Review all';

  @override
  String mem_next(String date) {
    return 'Next review: $date';
  }

  @override
  String get mem_due => 'Due now';

  @override
  String get mem_cards => 'Card';

  @override
  String get mem_blanks => 'Fill in the blanks';

  @override
  String get mem_initials => 'First letters';

  @override
  String get mem_show => 'Show answer';

  @override
  String get mem_again => 'Again';

  @override
  String get mem_known => 'I know it';

  @override
  String get mem_finished => 'Review finished!';

  @override
  String get mem_tap_word => 'Tap a blank to reveal the word';

  @override
  String get col_title => 'Study collections';

  @override
  String get col_subtitle => 'Gather verses, texts and links by topic';

  @override
  String get col_new => 'New collection';

  @override
  String get col_name => 'Topic';

  @override
  String get col_description => 'Description';

  @override
  String get col_empty => 'No collection yet.';

  @override
  String get col_entry_empty => 'This collection is empty.';

  @override
  String get col_add_verse => 'Add a verse';

  @override
  String get col_add_text => 'Add a paragraph';

  @override
  String get col_add_link => 'Add a jw.org link (article, video)';

  @override
  String get col_add_note => 'Add one of my notes';

  @override
  String get col_text => 'Text';

  @override
  String get col_link => 'Link';

  @override
  String get col_link_title => 'Title';

  @override
  String get col_source => 'Source';

  @override
  String get col_export => 'Export as PDF';

  @override
  String get col_copy => 'Copy text';

  @override
  String get col_choose => 'Add to which collection?';

  @override
  String get col_added => 'Added to the collection';

  @override
  String get va_title => 'Verse tools';

  @override
  String get va_memorize => 'Memorize';

  @override
  String get va_collect => 'Add to a collection';

  @override
  String get va_image => 'Create an image';

  @override
  String get va_memorized => 'Added to memorization';

  @override
  String get img_title => 'Verse image';

  @override
  String get img_style => 'Style';

  @override
  String get img_square => 'Square';

  @override
  String get img_story => 'Story';

  @override
  String get img_share => 'Share image';

  @override
  String get resume_title => 'Resume reading';

  @override
  String get home_customize => 'Customize home';

  @override
  String get home_customize_hint => 'Drag to reorder, switch off to hide';

  @override
  String get home_banner => 'Banner';

  @override
  String get home_daily => 'Daily text';

  @override
  String get home_resume => 'Resume reading';

  @override
  String get home_articles => 'Articles';

  @override
  String get home_favorites => 'Favorites';

  @override
  String get home_frequent => 'Frequently used';

  @override
  String get home_toolbox => 'Teaching toolbox';

  @override
  String get home_news => 'What’s new';

  @override
  String get home_online => 'Online';

  @override
  String get tts_title => 'Read aloud';

  @override
  String get tts_speed => 'Speed';

  @override
  String get tts_nothing => 'No text to read on this page';

  @override
  String get prep_title => 'Prepare the meetings';

  @override
  String get prep_subtitle => 'The week on one screen';

  @override
  String prep_percent(String n) {
    return '$n% prepared';
  }

  @override
  String get prep_open => 'Open';

  @override
  String get prep_none =>
      'This week’s content is not downloaded. Open the Meetings tab to download it.';

  @override
  String prep_week_total(String n) {
    return 'Week $n% prepared';
  }

  @override
  String get stats_title => 'Study statistics';

  @override
  String get stats_subtitle => 'Reading time, streaks and goal';

  @override
  String get stats_today => 'Today';

  @override
  String get stats_week => 'Last 7 days';

  @override
  String get stats_month => 'Last 30 days';

  @override
  String get stats_streak => 'Current streak';

  @override
  String get stats_best => 'Best streak';

  @override
  String stats_days(String n) {
    return '$n d';
  }

  @override
  String get stats_goal => 'Daily goal';

  @override
  String stats_minutes(String n) {
    return '$n min';
  }

  @override
  String get tm_title => 'Ministry timer';

  @override
  String get tm_subtitle => 'Track your time and add it to the report';

  @override
  String get tm_start => 'Start';

  @override
  String get tm_pause => 'Pause';

  @override
  String get tm_resume => 'Resume';

  @override
  String get tm_finish => 'Finish and add to report';

  @override
  String get tm_discard => 'Discard';

  @override
  String get tm_hours => 'Hours';

  @override
  String get tm_minutes => 'Minutes';

  @override
  String get tm_note => 'Note';

  @override
  String get tm_added => 'Added to the report';

  @override
  String get tm_running => 'Running';

  @override
  String get tm_paused => 'Paused';

  @override
  String get ag_title => 'Schedule';

  @override
  String get ag_subtitle => 'Visits, studies and field service';

  @override
  String get ag_new => 'New appointment';

  @override
  String get ag_kind => 'Type';

  @override
  String get ag_outing => 'Field service';

  @override
  String get ag_visit => 'Return visit';

  @override
  String get ag_study => 'Bible study';

  @override
  String get ag_other => 'Other';

  @override
  String get ag_name => 'Title';

  @override
  String get ag_date => 'Date';

  @override
  String get ag_time => 'Time';

  @override
  String get ag_place => 'Place';

  @override
  String get ag_with => 'With';

  @override
  String get ag_with_pick => 'Pick from my contacts';

  @override
  String get ag_notes => 'Notes';

  @override
  String get ag_reminder => 'Remind me';

  @override
  String get ag_upcoming => 'Upcoming';

  @override
  String get ag_past => 'Past';

  @override
  String get ag_empty => 'No appointment.';

  @override
  String get ag_notifications => '“Who I’m going with” notifications';

  @override
  String get ag_notifications_sub => 'A reminder before each appointment';

  @override
  String get ag_lead => 'Notify me';

  @override
  String get ag_lead_hour => '1 hour before';

  @override
  String get ag_lead_evening => 'The day before at 7 pm';

  @override
  String get ag_lead_both => 'Both';

  @override
  String ag_notif_with(String names) {
    return 'With $names';
  }

  @override
  String get pr_title => 'Presentations';

  @override
  String get pr_subtitle => 'Prepare what to show each person';

  @override
  String get pr_new => 'New presentation';

  @override
  String get pr_person => 'Person';

  @override
  String get pr_topic => 'Topic';

  @override
  String get pr_question => 'Question to ask';

  @override
  String get pr_verse => 'Verse';

  @override
  String get pr_publication => 'Publication or video';

  @override
  String get pr_link => 'jw.org link';

  @override
  String get pr_open_verse => 'Open the verse';

  @override
  String get pr_open_link => 'Show the publication';

  @override
  String get pr_letter => 'Write a letter';

  @override
  String get pr_empty => 'No presentation yet.';

  @override
  String get as_title => 'My assignments';

  @override
  String get as_subtitle => 'Topics, dates, reminders and timer';

  @override
  String get as_new => 'New assignment';

  @override
  String get as_type => 'Type';

  @override
  String get as_reading => 'Bible reading';

  @override
  String get as_initial => 'Starting a conversation';

  @override
  String get as_follow => 'Following up';

  @override
  String get as_disciples => 'Making disciples';

  @override
  String get as_beliefs => 'Explaining your beliefs';

  @override
  String get as_talk => 'Talk';

  @override
  String get as_other => 'Other';

  @override
  String get as_topic => 'Topic';

  @override
  String get as_week => 'Week';

  @override
  String get as_duration => 'Duration (min)';

  @override
  String get as_assistant => 'Assistant';

  @override
  String get as_lesson => 'Lesson';

  @override
  String get as_prep => 'Preparation notes';

  @override
  String as_time(String date, String time) {
    return '$date at $time';
  }

  @override
  String as_around(String time) {
    return 'Your part around $time';
  }

  @override
  String get as_no_congregation =>
      'Set the midweek meeting day and time in your congregation';

  @override
  String get as_timer => 'Timer';

  @override
  String get as_empty => 'No upcoming assignment.';

  @override
  String get as_from_program => 'Pick from the program';

  @override
  String get as_program => 'Midweek meeting timetable';

  @override
  String get as_program_sub => 'Estimated times from this week’s workbook';

  @override
  String get as_program_none => 'This week’s workbook is not downloaded';

  @override
  String as_reminder_body(String date) {
    return 'Assignment on $date';
  }

  @override
  String get an_title => 'Assembly notebook';

  @override
  String get an_subtitle => 'Notes per talk and summary';

  @override
  String get an_new_event => 'New assembly';

  @override
  String get an_event_name => 'Name';

  @override
  String get an_theme => 'Theme';

  @override
  String get an_new_talk => 'New talk';

  @override
  String get an_talk_title => 'Talk title';

  @override
  String get an_speaker => 'Speaker';

  @override
  String get an_notes => 'Notes';

  @override
  String get an_verses => 'Verses (separated by ;)';

  @override
  String get an_empty => 'No assembly yet.';

  @override
  String get an_takeaway => 'What I want to apply';

  @override
  String get lock_title => 'Lock and encryption';

  @override
  String get lock_subtitle => 'Passcode or fingerprint for ministry and notes';

  @override
  String get lock_enable => 'Turn on the lock';

  @override
  String get lock_disable => 'Turn off the lock';

  @override
  String get lock_code => 'Passcode (at least 4 characters)';

  @override
  String get lock_code_again => 'Confirm passcode';

  @override
  String get lock_current => 'Current passcode';

  @override
  String get lock_wrong => 'Wrong passcode';

  @override
  String get lock_mismatch => 'The passcodes do not match';

  @override
  String get lock_short => 'The passcode is too short';

  @override
  String get lock_warning =>
      'Without this passcode the encrypted data is lost for good: nobody can recover it. Keep it somewhere safe.';

  @override
  String get lock_scope =>
      'Encrypted: contacts’ addresses, phones, emails and comments, visit, study and ministry notes, territories, letters, presentations and schedule. Names and your study notes are not encrypted.';

  @override
  String get lock_predication => 'Protect the ministry';

  @override
  String get lock_notes => 'Protect the Personal page and notes';

  @override
  String get lock_biometric => 'Unlock with fingerprint or face';

  @override
  String get lock_now => 'Lock now';

  @override
  String get lock_enter => 'Enter your passcode';

  @override
  String get lock_unlock => 'Unlock';

  @override
  String get lock_working => 'Encrypting…';

  @override
  String get bk_title => 'Automatic backup';

  @override
  String get bk_subtitle => 'Regular copies with history';

  @override
  String get bk_frequency => 'Frequency';

  @override
  String get bk_never => 'Off';

  @override
  String get bk_daily => 'Daily';

  @override
  String get bk_weekly => 'Weekly';

  @override
  String get bk_drive => 'Also upload to Google Drive';

  @override
  String get bk_drive_sub => 'Replaces the Drive backup with the latest copy';

  @override
  String get bk_now => 'Back up now';

  @override
  String get bk_done => 'Backup created';

  @override
  String get bk_failed => 'The backup failed';

  @override
  String get bk_history => 'History';

  @override
  String get bk_empty => 'No backup yet.';

  @override
  String get bk_restore => 'Restore';

  @override
  String get bk_restore_confirm =>
      'Current data will be replaced by this backup. Continue?';

  @override
  String get bk_restored => 'Backup restored';

  @override
  String get bk_local =>
      'Copies stay inside the app: uninstalling Everary deletes them. Export one or turn on Google Drive to keep it elsewhere.';

  @override
  String get bk_export => 'Export';

  @override
  String get qs_title => 'Quick search';

  @override
  String get qs_hint => 'John 3:16, publication, feature…';

  @override
  String get qs_verse => 'Open the verse';

  @override
  String qs_everywhere(String query) {
    return 'Search “$query” everywhere';
  }

  @override
  String get qs_feature => 'Feature';

  @override
  String get prep_resume => 'Continue where I left off';

  @override
  String get rp_six_months => 'Whole Bible in 6 months';

  @override
  String get rp_two_years => 'Whole Bible in 2 years';

  @override
  String get rp_ninety => 'Whole Bible in 90 days';

  @override
  String get rp_hebrew => 'Hebrew Scriptures';

  @override
  String get rp_gospels_acts => 'Gospels and Acts';

  @override
  String get rp_acts => 'Acts of Apostles';

  @override
  String get rp_paul => 'Paul\'s letters';

  @override
  String get rp_letters => 'James to Jude';

  @override
  String get rp_revelation => 'Revelation';

  @override
  String get rp_genesis => 'Genesis';

  @override
  String get rp_pentateuch => 'The first five books';

  @override
  String get rp_history => 'Historical books';

  @override
  String get rp_kings => 'The kings of Israel';

  @override
  String get rp_job => 'Job';

  @override
  String get rp_psalms => 'Psalms';

  @override
  String get rp_proverbs => 'Proverbs, one chapter a day';

  @override
  String get rp_poetry => 'Poetic books';

  @override
  String get rp_major_prophets => 'Major prophets';

  @override
  String get rp_minor_prophets => 'Minor prophets';

  @override
  String get rp_prophets => 'All the prophets';

  @override
  String get rp_mode => 'I choose';

  @override
  String get rp_per_day => 'Chapters per day';

  @override
  String get rp_amount => 'How many';

  @override
  String get rp_personal => 'My Bible reading';

  @override
  String get rp_personal_hint =>
      'Enter the verse you are at, then use “Finish at this verse” while reading.';

  @override
  String get rp_personal_choose => 'Choose the verse';

  @override
  String get rp_personal_ref => 'Verse (e.g. Genesis 3:1)';

  @override
  String get rp_personal_invalid => 'Reference not recognised';

  @override
  String rp_personal_next(String ref) {
    return 'Next reading: $ref';
  }

  @override
  String get rp_finish_here => 'Finish at this verse';

  @override
  String get rp_finish_verse => 'Last verse read';

  @override
  String get mem_suggestions => 'Well-known verses to learn';

  @override
  String get mem_other => 'Others';

  @override
  String get terr_ongoing => 'In progress';

  @override
  String get terr_finished => 'Finished';

  @override
  String get terr_go => 'Go there';

  @override
  String get layout_customize => 'Customize';

  @override
  String get layout_status => 'My status';

  @override
  String get layout_study => 'Personal study';

  @override
  String get layout_notes => 'Notes and tags';

  @override
  String get layout_summary => 'My hours';

  @override
  String get layout_congregation => 'My congregation';

  @override
  String get layout_week => 'Week selector';

  @override
  String get theme_ocean => 'Ocean';

  @override
  String get theme_lavender => 'Lavender';

  @override
  String get theme_sunset => 'Sunset';

  @override
  String get theme_cherry => 'Cherry';

  @override
  String get theme_sand => 'Sand';

  @override
  String get theme_slate => 'Slate';

  @override
  String get theme_coffee => 'Coffee';

  @override
  String get theme_mint => 'Mint';

  @override
  String get theme_night => 'Golden night';

  @override
  String get theme_contrast => 'High contrast';

  @override
  String get theme_paper => 'Paper';

  @override
  String get theme_graphite => 'Graphite';

  @override
  String get theme_bar => 'Top and bottom bars';

  @override
  String get theme_text => 'Text';

  @override
  String get theme_corners => 'Corners';

  @override
  String get theme_default => 'Default';

  @override
  String get theme_corners_square => 'Square';

  @override
  String get theme_corners_round => 'Rounded';

  @override
  String get theme_corners_very => 'Very rounded';

  @override
  String get theme_font => 'Font';

  @override
  String get theme_font_reading => 'Reading';

  @override
  String get tts_voice => 'Reading voice';

  @override
  String get tts_voice_subtitle => 'The voice used when a text has no audio';

  @override
  String get tts_voice_default => 'System voice';

  @override
  String tts_voice_number(String n) {
    return 'Voice $n';
  }

  @override
  String get tts_no_voice =>
      'No voice installed for this language. Add one in your device settings.';

  @override
  String get tts_sample => 'This is the voice that will read your texts.';

  @override
  String get mem_quiz => 'Quiz';

  @override
  String get mem_quiz_question => 'Which verse is this?';

  @override
  String get mem_next_card => 'Next';

  @override
  String get mem_good => 'Correct!';

  @override
  String mem_wrong(String ref) {
    return 'It was $ref';
  }

  @override
  String get layout_reading => 'Bible reading';

  @override
  String get w_reading_title => 'Bible reading';

  @override
  String get w_reading_desc => 'The next passage to read, one tap away';

  @override
  String get w_reading_none => 'Choose a reading plan';

  @override
  String get let_optional => 'optional';

  @override
  String get ag_other_name => 'Other name';

  @override
  String get quiz_easy => 'Easy';

  @override
  String get quiz_medium => 'Medium';

  @override
  String get quiz_hard => 'Hard';

  @override
  String get quiz_mine => 'My verses';

  @override
  String quiz_score(String good, String total) {
    return '$good right out of $total';
  }

  @override
  String get quiz_empty => 'Download a Bible or add verses to memorize.';

  @override
  String get qs_person => 'Person';

  @override
  String get qs_tag => 'Tag';

  @override
  String get qs_note => 'Note';

  @override
  String get qs_category => 'Publications';

  @override
  String get qs_recent => 'Recent search';

  @override
  String get qs_clear => 'Clear search history';

  @override
  String get prep_show_all => 'Expand all';

  @override
  String get prep_hide_all => 'Collapse all';

  @override
  String get tts_preparing => 'Preparing audio…';

  @override
  String get tts_listen => 'Read aloud';

  @override
  String get col_missing => 'This item no longer exists.';

  @override
  String get col_remove => 'Remove from collection';

  @override
  String get col_copied => 'Text copied';

  @override
  String get plan_title => 'Personal study plans';

  @override
  String get plan_subtitle =>
      'Articles, videos and verses to study, ticked off as you go';

  @override
  String get plan_new => 'Study plan';

  @override
  String get plan_empty =>
      'Create a plan, then add articles, videos or verses. The “Add to a collection” menu also works with your plans.';

  @override
  String get plan_add_article => 'An article';

  @override
  String get plan_add_media => 'A video or audio';

  @override
  String get plan_schedule => 'Schedule a date';

  @override
  String plan_planned(String date) {
    return 'Planned for $date';
  }

  @override
  String get history_reopen_impossible =>
      'Open this article again from JW Documents.';

  @override
  String get bk_destination => 'Save to';

  @override
  String get bk_on_device => 'This device';

  @override
  String get bk_drive_info =>
      'The latest backup is sent to Google Drive; no copy is kept on the device.';

  @override
  String get bk_restore_drive => 'Restore from Google Drive';

  @override
  String get label_video => 'Video';

  @override
  String get label_audio_description => 'Audio description';

  @override
  String get label_songs => 'Songs';

  @override
  String get col_share_file => 'Share with Everary';

  @override
  String get col_import => 'Import';

  @override
  String get col_imported => 'Collection added';

  @override
  String get col_import_error => 'This file is not an Everary collection';

  @override
  String prep_weekly_reading(String passage) {
    return 'Lecture hebdomadaire : $passage';
  }

  @override
  String get prep_reminder_title => 'Prepare for the meeting';

  @override
  String get prep_reminder_subtitle =>
      'The evening before at 7 pm, if preparation is not finished';

  @override
  String get prep_reminder_no_days =>
      'Set your congregation\'s meeting days to get this reminder';

  @override
  String prep_reminder_body(String meeting, String percent) {
    return '$meeting tomorrow: $percent% prepared';
  }

  @override
  String get col_reorder => 'Reorder';

  @override
  String get perso_section_appearance => 'Aparência';

  @override
  String get perso_section_lists => 'Listas';

  @override
  String get perso_section_navigation => 'Navegação';

  @override
  String get perso_section_pages => 'Seções das páginas';

  @override
  String get perso_reduce_motion => 'Reduzir animações';

  @override
  String get perso_file_size => 'Mostrar tamanho dos arquivos';

  @override
  String get perso_year_symbol => 'Mostrar ano e símbolo';

  @override
  String get perso_tile_size => 'Tamanho dos blocos';

  @override
  String get perso_tile_title_lines => 'Linhas de título dos blocos';

  @override
  String get perso_home_dividers => 'Linhas entre seções';

  @override
  String get perso_resume_count => 'Leituras para retomar';

  @override
  String get perso_nav_labels => 'Rótulos da barra inferior';

  @override
  String get perso_reset => 'Redefinir personalização';

  @override
  String get perso_title => 'Personalisation';

  @override
  String get perso_subtitle => 'Startup, sizes, pages and links';

  @override
  String get perso_start_tab => 'Tab opened at startup';

  @override
  String get perso_text_size => 'App text size';

  @override
  String get perso_thumbnail_size => 'Thumbnail size';

  @override
  String get perso_notes_count => 'Notes shown on the Personal page';

  @override
  String get perso_tags_count => 'Categories shown on the Personal page';

  @override
  String get featured_title => 'Featured';

  @override
  String get featured_recent => 'Recently Featured';

  @override
  String get settings_show_search_tab => 'Show the Search tab';

  @override
  String get settings_show_search_tab_subtitle =>
      'Adds a “Search” tab after “Personal”';

  @override
  String get set_cat_appearance => 'Aparência';

  @override
  String get set_cat_appearance_sub => 'Tema, cores, texto, miniaturas';

  @override
  String get set_cat_navigation => 'Início e navegação';

  @override
  String get set_cat_navigation_sub => 'Arranque, separadores, rotação, saída';

  @override
  String get set_cat_reading => 'Leitura';

  @override
  String get set_cat_reading_sub =>
      'Apresentação de documentos, descrições, voz';

  @override
  String get set_cat_media => 'Áudio e vídeo';

  @override
  String get set_cat_media_sub => 'Velocidade, legendas, listas, ecrãs';

  @override
  String get set_cat_languages => 'Idiomas';

  @override
  String get set_cat_languages_sub => 'Aplicação e biblioteca';

  @override
  String get set_cat_notifications => 'Notificações';

  @override
  String get set_cat_notifications_sub => 'Lembretes e transferências';

  @override
  String get set_cat_network => 'Transferências e rede';

  @override
  String get set_cat_network_sub => 'Dados móveis, modo offline';

  @override
  String get set_cat_data => 'Cópia de segurança e dados';

  @override
  String get set_cat_data_sub => 'Nuvem, importar, exportar, cópia automática';

  @override
  String get set_cat_tools => 'Segurança e ferramentas';

  @override
  String get set_cat_tools_sub => 'Bloqueio, widgets';

  @override
  String get set_cat_storage => 'Armazenamento e diagnóstico';

  @override
  String get set_cat_storage_sub => 'Cache, registo';

  @override
  String get set_cat_about => 'Acerca de';

  @override
  String get set_cat_about_sub => 'Versão, avisos legais';

  @override
  String get set_text_size => 'Tamanho do texto dos documentos';

  @override
  String get set_keep_screen_on => 'Manter o ecrã ligado';

  @override
  String get set_confirm_quit => 'Confirmar antes de sair';

  @override
  String get set_orientation => 'Rotação do ecrã';

  @override
  String get set_orientation_auto => 'Automática';

  @override
  String get set_orientation_portrait => 'Vertical';

  @override
  String get set_orientation_landscape => 'Horizontal';

  @override
  String get set_video_speed => 'Velocidade dos vídeos';

  @override
  String get set_audio_speed => 'Velocidade do áudio';

  @override
  String get set_subtitles => 'Legendas por predefinição';

  @override
  String get set_search => 'Pesquisar uma definição';

  @override
  String get set_seek_back => 'Salto para trás';

  @override
  String get set_seek_forward => 'Salto para a frente';

  @override
  String get set_sleep_timer => 'Temporizador';

  @override
  String set_sleep_until(String time) {
    return 'Para às $time';
  }

  @override
  String get set_greeting => 'Saudação no Início';

  @override
  String get set_hello_day => 'Olá';

  @override
  String get set_hello_evening => 'Boa noite';

  @override
  String get set_accent => 'Cor de destaque';

  @override
  String get set_default => 'Predefinido';

  @override
  String get set_layout => 'Disposição dos documentos';

  @override
  String get set_hide_par_numbers => 'Ocultar números de parágrafo';

  @override
  String get set_hide_images => 'Ocultar ilustrações';

  @override
  String get set_dim_images => 'Atenuar imagens no modo escuro';

  @override
  String get set_video_loop => 'Repetição de vídeos';

  @override
  String get set_audio_loop => 'Repetição do áudio';

  @override
  String get set_loop_one => 'A faixa atual';

  @override
  String get set_loop_all => 'Toda a lista';

  @override
  String get set_video_volume => 'Volume dos vídeos';

  @override
  String get set_audio_volume => 'Volume do áudio';

  @override
  String get set_meeting_times => 'Horários na reunião Vida e Ministério';

  @override
  String get common_reset => 'Reset';

  @override
  String get hub_sign_in => 'Sign in with JW Hub';

  @override
  String get hub_sign_in_subtitle => 'Profile, events and documents';

  @override
  String get hub_session_expired => 'Session expired: tap to sign in again';

  @override
  String get note_open_full_screen => 'Open note full screen';

  @override
  String get fb_new_bug => 'New bug report';

  @override
  String get fb_new_suggestion => 'New suggestion';

  @override
  String get fb_new_reply => 'New reply';

  @override
  String get fb_new_comment => 'New comment';

  @override
  String get fb_new_like => 'New like';

  @override
  String get fb_new_comment_like => 'Like on a comment';

  @override
  String get section_main => 'Main publications';

  @override
  String get section_organize => 'Arrange sections';

  @override
  String get notif_alert_title => 'New jw.org alert';

  @override
  String get notif_article_title => 'Nouvel article sur jw.org';

  @override
  String get va_second_screen => 'Afficher sur le second écran';

  @override
  String get va_second_screen_off => 'Retirer le verset du second écran';

  @override
  String get settings_auto_verse_display =>
      'Afficher automatiquement les versets consultés';

  @override
  String get notif_news_title => 'New on jw.org';

  @override
  String get notif_alert_setting => 'jw.org alerts';

  @override
  String get notif_alert_setting_sub =>
      'Be told about a new alert, even when the app is closed (Android)';

  @override
  String get notif_news_setting => 'What\'s new';

  @override
  String get notif_news_setting_sub =>
      'Be told about new content on jw.org, even when the app is closed (Android)';

  @override
  String get notif_forum_setting => 'Suggestions and bugs';

  @override
  String get notif_forum_setting_sub => 'New feedback, replies and likes';

  @override
  String get ag_lead_day => '24 h before';

  @override
  String get ag_lead_week => '1 week before';

  @override
  String get notif_events => 'Events';

  @override
  String get map_title => 'Map';

  @override
  String get map_halls => 'Kingdom Halls';

  @override
  String get map_north => 'Point north';

  @override
  String get map_geocode_title => 'Place addresses';

  @override
  String get map_geocode_info =>
      'To place brothers and sisters and halls on the map, their addresses are sent to the OpenStreetMap search service. Names are not sent.';

  @override
  String get terr_finished_list => 'Completed territories';

  @override
  String get terr_none_finished => 'No completed territory';

  @override
  String get feedback_new_badge => 'NEW';

  @override
  String get report_nwp_missing => 'NW Publisher is not installed';

  @override
  String get message_publication_import_needed =>
      'This publication is not available online. Import it from a file.';

  @override
  String get search_global => 'Global search';

  @override
  String get day_today => 'Today';

  @override
  String get day_tomorrow => 'Tomorrow';

  @override
  String day_in(String days) {
    return 'In $days days';
  }

  @override
  String get cal_add => 'Add to my calendar';

  @override
  String get cal_add_meetings => 'Add meetings to calendar';

  @override
  String get map_nearby => 'Around me';

  @override
  String map_unplaced(String count) {
    return 'Addresses not found: $count';
  }

  @override
  String get home_week => 'My week';

  @override
  String home_prepared(String percent) {
    return '$percent% prepared';
  }

  @override
  String get action_call => 'Call';

  @override
  String get video_latest_none => 'No new video available';

  @override
  String get video_watch_now => 'Watch now';

  @override
  String get map_style_title => 'Type de carte';

  @override
  String get map_style_standard => 'Plan';

  @override
  String get map_style_relief => 'Relief';

  @override
  String get map_style_cycle => 'Vélo';

  @override
  String get map_style_satellite => 'Satellite (France)';

  @override
  String get map_dark_title => 'Carte sombre';

  @override
  String get map_dark_auto => 'Comme l\'application';

  @override
  String get map_dark_on => 'Toujours';

  @override
  String get map_dark_off => 'Jamais';

  @override
  String get map_see_more => 'Voir plus';

  @override
  String get map_search_label => 'Adresse ou lieu';

  @override
  String get map_search_unreachable =>
      'OpenStreetMap ne répond pas. Vérifiez la connexion puis réessayez.';

  @override
  String map_placing(String count) {
    return 'Placement de $count adresses sur la carte…';
  }

  @override
  String get cong_refresh_all => 'Tout actualiser';

  @override
  String get contacts_refresh => 'Actualiser depuis les contacts';

  @override
  String contacts_refresh_done(String count) {
    return 'Fiches mises à jour : $count';
  }

  @override
  String get agenda_open_hub => 'Ouvrir JW Hub';

  @override
  String get notif_update_title => 'Mise à jour d’Everary';

  @override
  String notif_update_body(String version) {
    return 'La version $version est disponible';
  }

  @override
  String get notif_update_setting => 'Mises à jour de l’application';

  @override
  String get notif_update_setting_sub =>
      'Être prévenu d’une nouvelle version, même application fermée';

  @override
  String get notif_background_title => 'Vérification application fermée';

  @override
  String get notif_background_never =>
      'Pas encore effectuée. Autorisez l\'application à travailler en arrière-plan.';

  @override
  String notif_background_last(String date) {
    return 'Dernière vérification : $date';
  }

  @override
  String get notif_background_allow => 'Autoriser';

  @override
  String get search_verse_cited => 'Cité dans les publications';

  @override
  String get fb_to_test => 'À tester : est-ce réglé ?';

  @override
  String fb_to_test_body(String title) {
    return '« $title » est en test. Dites-nous en commentaire si c\'est résolu ou non.';
  }

  @override
  String get search_history_remove =>
      'Retirer cette recherche de l\'historique ?';

  @override
  String get let_show_recipient => 'Indiquer un destinataire';

  @override
  String get let_add_verse => 'Ajouter un verset';

  @override
  String get label_other_songs => 'Autres cantiques';
}
