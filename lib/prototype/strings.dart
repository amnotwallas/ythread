import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Interface languages, each written in its own language.
const languages = {'en': 'English', 'es': 'Español'};

/// Spanish strings that were asked for and are missing. Checked by the tests.
@visibleForTesting
final missingStrings = <String>{};

extension Strings on BuildContext {
  /// The English text is the key. This is enough for the prototype; the app
  /// itself will use generated localizations.
  String tr(String en, [List<Object> args = const []]) {
    var s = en;
    if (Localizations.localeOf(this).languageCode == 'es') {
      final found = _es[en];
      if (found == null && kDebugMode) missingStrings.add(en);
      s = found ?? en;
    }
    for (final (i, a) in args.indexed) {
      s = s.replaceAll('{$i}', '$a');
    }
    return s;
  }
}

const _es = {
  // Welcome
  'Opening yThread': 'Abriendo yThread',
  'One step at a time': 'Un paso a la vez',
  'You only see what comes now.\nThe rest can wait.':
      'Solo ves lo que toca ahora.\nLo demás espera.',
  'Set distractions aside': 'Aparta lo que te distraiga',
  'Something crossed your mind?\nNote it and carry on.':
      '¿Se te ocurre algo?\nAnótalo y sigue con lo tuyo.',
  'Return to your thread': 'Vuelve a tu hilo',
  'If you close the app, your step waits where you left it.':
      'Si cierras la app, tu paso te espera donde lo dejaste.',
  'Page {0} of {1}': 'Página {0} de {1}',
  'Continue': 'Continuar',
  'Swipe to see more': 'Desliza para ver más',
  'Skip': 'Omitir',
  'Take my first step': 'Dar mi primer paso',
  'Open the document': 'Abrir el documento',
  'You left off here': 'Te quedaste aquí',
  'Buy milk': 'Comprar leche',
  'Reply to Ana': 'Responder a Ana',
  'Find that song': 'Buscar esa canción',
  'What is your first step?': '¿Cuál es tu primer paso?',
  'For example: open the book': 'Por ejemplo: abrir el libro',
  'Start': 'Empezar',
  'Not now': 'Ahora no',
  'My first task': 'Mi primera tarea',

  // Language
  'Language': 'Idioma',
  'Language: {0}': 'Idioma: {0}',
  'Same as device': 'El del teléfono',

  // Navigation and Today
  'Today': 'Hoy',
  'Agenda': 'Agenda',
  'Inbox': 'Bandeja',
  'Settings': 'Ajustes',
  'Now': 'Ahora',
  'Paused': 'En pausa',
  'Finished': 'Terminaste',
  'Next': 'Sigue',
  'Next, at {0}': 'Sigue a las {0}',
  'Choose another': 'Elegir otra',
  'Go to Agenda': 'Ir a Agenda',
  'Undo': 'Deshacer',
  '{0}, {1} of {2}': '{0}, {1} de {2}',
  'Resume': 'Retomar',
  'Capture a thought': 'Apartar una idea',
  'Upcoming': 'Después',
  'Someday': 'Algún día',
  'Important': 'Importante',

  // Inbox
  'Nothing waiting. Thoughts you capture branch off here.':
      'No hay nada pendiente. Las ideas que apartes llegan aquí.',
  'Thoughts you set aside. Sort them whenever you like.':
      'Ideas que apartaste. Ordénalas cuando quieras.',
  'Make it a task': 'Hacerla tarea',
  'Add as a step': 'Agregar como paso',
  'Let it go': 'Dejarla ir',
  'Just now': 'Ahora mismo',

  // Focus and capture
  'Back to Today': 'Volver a Hoy',
  'That was the last step.': 'Ese era el último paso.',
  'Nothing else is waiting on this task.':
      'No queda nada pendiente en esta tarea.',
  '1 thought kept for later': '1 idea apartada para después',
  '{0} thoughts kept for later': '{0} ideas apartadas para después',
  'Finish task': 'Terminar tarea',
  'Step done': 'Paso listo',
  'Pause': 'Pausar',
  'I’m stuck': 'Me trabé',
  'Capture': 'Apartar',
  'What crossed your mind?': '¿Qué se te ocurrió?',
  'Goes to your inbox': 'Va a tu bandeja',
  'Keep it': 'Guardar',
  'Kept. Back to: {0}': 'Guardada. De vuelta a: {0}',
  'Do something smaller': 'Haz algo más pequeño',
  'Switch to an easier task': 'Cambiar a una tarea más fácil',

  // Resume and overwhelmed
  'The last thing you finished': 'Lo último que terminaste',
  'Paused yesterday\nat 18:40': 'En pausa desde ayer\na las 18:40',
  'You were about to': 'Estabas por',
  'Your note: {0}': 'Tu nota: {0}',
  'Not this one now': 'Este no, por ahora',
  'Close': 'Cerrar',
  '{0} pending tasks, set aside for now':
      '{0} tareas pendientes, apartadas por ahora',
  'Leave the rest where it is. Only this:':
      'Deja lo demás donde está. Solo esto:',
  'Start with this': 'Empezar con esto',
  'Show me a different one': 'Muéstrame otra',

  // Agenda
  'Already done': 'Ya está hecha',
  'Mark as not done': 'Marcar como pendiente',
  'Move to today': 'Mover a hoy',
  'Move to tomorrow': 'Mover a mañana',
  'Leave for someday': 'Dejar para algún día',

  // Settings
  'Look': 'Apariencia',
  'Appearance': 'Tema',
  'System': 'Sistema',
  'Light': 'Claro',
  'Dark': 'Oscuro',
  'Reminders': 'Recordatorios',
  'Remind me to pick things up': 'Recordarme retomar lo pendiente',
  'How often': 'Frecuencia',
  'Twice a day at most': 'Máximo dos veces al día',
  'Quiet hours': 'Horas de silencio',
  '22:00 to 08:00': 'De 22:00 a 08:00',
  'Privacy': 'Privacidad',
  'Show step in notifications': 'Mostrar el paso en las notificaciones',
  'When off, reminders only say that a task is waiting.':
      'Si lo apagas, solo dirán que hay una tarea esperando.',
  'Show step on the widget': 'Mostrar el paso en el widget',
  'Your data': 'Tus datos',
  'Export a copy': 'Exportar una copia',
  'A JSON file, saved where you choose.':
      'Un archivo JSON, guardado donde elijas.',
  'Import a copy': 'Importar una copia',
  'Prototype': 'Prototipo',
  'All screens': 'Todas las pantallas',
  'For design review. Not part of the app.':
      'Para revisar el diseño. No es parte de la app.',

  // Widget preview
  'Step {0} of {1}': 'Paso {0} de {1}',
  'Your next step is ready': 'Tu siguiente paso está listo',
  'Small': 'Pequeño',
  'Step hidden': 'Paso oculto',

  // Sample data
  'Saturday 26 December': 'Sábado 26 de diciembre',
  'Renew passport': 'Renovar el pasaporte',
  'The office only takes card payments.':
      'En la oficina solo aceptan pago con tarjeta.',
  'Check which documents are needed': 'Revisar qué documentos piden',
  'Find the old passport in the blue folder':
      'Buscar el pasaporte viejo en la carpeta azul',
  'Take a photo against the white wall':
      'Tomar una foto frente a la pared blanca',
  'Book the appointment': 'Reservar la cita',
  'Send the invoice to Marta': 'Enviar la factura a Marta',
  '17:00': '17:00',
  'Water the balcony plants': 'Regar las plantas del balcón',
  'Every 3 days': 'Cada 3 días',
  'Confirm the dentist': 'Confirmar la cita con el dentista',
  'Tomorrow': 'Mañana',
  'Pay rent': 'Pagar la renta',
  'Fri 1 Jan': 'Vie 1 ene',
  'Every month': 'Cada mes',
  'Slides for the project review': 'Diapositivas para revisar el proyecto',
  'Tue 5 Jan': 'Mar 5 ene',
  '4 steps': '4 pasos',
  'Learn to sharpen kitchen knives': 'Aprender a afilar cuchillos',
  'Sort the photo archive': 'Ordenar el archivo de fotos',
  '2 steps': '2 pasos',
  'Fix the squeaky door': 'Arreglar la puerta que rechina',
  'Is the car insurance due this month?': '¿El seguro del auto vence este mes?',
  '9:38': '9:38',
  'Reply to Ana about Saturday': 'Responderle a Ana sobre el sábado',
  '9:12': '9:12',
  'Buy printer paper': 'Comprar papel para la impresora',
  'Yesterday': 'Ayer',
  'Stand up and walk to the shelf': 'Levantarte y caminar al estante',
  'Take down the blue folder, nothing else': 'Bajar la carpeta azul, nada más',
  'Look for two minutes, then decide': 'Buscar dos minutos y luego decidir',
  'Do it for two minutes, then decide': 'Hacerlo dos minutos y luego decidir',
  'Get out what you need, nothing else': 'Sacar lo que necesitas, nada más',
  'Do only the first half': 'Hacer solo la primera mitad',
  'About 5 minutes. Nothing to prepare.': 'Unos 5 minutos. Nada que preparar.',
  'One short call.': 'Una llamada corta.',
  'The oil is already in the kitchen.': 'El aceite ya está en la cocina.',
};
