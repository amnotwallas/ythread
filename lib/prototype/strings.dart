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
    var s = translate(en, Localizations.localeOf(this).languageCode);
    for (final (i, a) in args.indexed) {
      s = s.replaceAll('{$i}', '$a');
    }
    return s;
  }
}

/// For what is said with no screen to ask, such as a notification.
String translate(String en, String language) {
  if (language != 'es') return en;
  final found = _es[en];
  if (found == null && kDebugMode) missingStrings.add(en);
  return found ?? en;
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

  // Language
  'Language': 'Idioma',
  'Language: {0}': 'Idioma: {0}',
  'Same as device': 'El del teléfono',

  // Navigation and Today
  'Today': 'Hoy',
  'Agenda': 'Agenda',
  'Reminders': 'Avisos',
  '{0}, something new': '{0}, algo nuevo',
  'Settings': 'Ajustes',
  'Now': 'Ahora',
  'Paused': 'En pausa',
  'Finished': 'Terminaste',
  'Next': 'Sigue',
  'Next, at {0}': 'Sigue a las {0}',
  'Choose another': 'Elegir otra',
  'Go to Agenda': 'Ir a Agenda',
  'Nothing in progress': 'Nada en marcha',
  'Undo': 'Deshacer',
  '{0}, {1} of {2}': '{0}, {1} de {2}',
  'Resume': 'Retomar',
  'Write something down': 'Anotar algo',
  'Upcoming': 'Después',
  'Someday': 'Algún día',

  // The step in progress, and writing something down
  'Back to Today': 'Volver a Hoy',
  'Step done': 'Paso listo',
  'Pause': 'Pausar',
  'I’m stuck': 'Me trabé',
  'What crossed your mind?': '¿Qué se te ocurrió?',
  'Keep it': 'Guardar',
  'Kept. Back to: {0}': 'Guardada. De vuelta a: {0}',
  'Do something smaller': 'Haz algo más pequeño',
  'Switch to an easier task': 'Cambiar a una tarea más fácil',

  // Overwhelmed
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

  // Task
  'Ideas': 'Ideas',
  'Idea': 'Idea',
  'Task': 'Tarea',
  'Name': 'Nombre',
  'Step': 'Paso',
  'Note': 'Nota',
  'Steps': 'Pasos',
  'Add a date': 'Poner fecha',
  'Add a note': 'Agregar una nota',
  'Add a step': 'Agregar un paso',
  'Delete': 'Borrar',
  'Another day': 'Otro día',
  'Time': 'Hora',
  'No time': 'Sin hora',
  'Remind me': 'Avisarme',
  'Allow notifications': 'Permitir notificaciones',
  'A task is waiting': 'Te espera una tarea',
  'Your task is where you left it': 'Tu tarea sigue donde la dejaste',
  'First step: {0}': 'Primer paso: {0}',
  'You left off at: {0}': 'Te quedaste en: {0}',
  'In an hour': 'En una hora',
  'Done': 'Listo',

  // Reminders
  'Arrived': 'Llegaron',
  'Coming up': 'Por llegar',
  'Nothing here': 'Nada por aquí',

  // Settings
  'Look': 'Apariencia',
  'Appearance': 'Tema',
  'System': 'Sistema',
  'Light': 'Claro',
  'Dark': 'Oscuro',
  'Privacy': 'Privacidad',
  'Show the task in notifications': 'Mostrar la tarea en las notificaciones',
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

  'About yThread': 'Sobre yThread',
  'Start the tutorial': 'Empezar el tutorial',
  'Licenses': 'Licencias',

  // Privacy
  'What you write stays on your phone.':
      'Lo que escribas se queda en tu teléfono.',
  'What you write stays on your phone':
      'Lo que escribes se queda en tu teléfono',
  'yThread does not use the internet': 'yThread no usa internet',
  'No accounts, no ads, no statistics.':
      'No hay cuentas, anuncios ni estadísticas.',
  'It is left out of your phone’s backups':
      'No entra en las copias de seguridad del teléfono',
  'A new phone starts empty.': 'En un teléfono nuevo empiezas de cero.',
  'Deleting the app deletes everything': 'Si borras la app, se borra todo',

  // Tutorial
  'Get to know yThread': 'Conoce yThread',
  'Tap “Step done” below': 'Toca “Paso\u00a0listo” abajo',
  'Write something down with the +': 'Anota algo con el +',
  'See what “I’m stuck” offers': 'Mira qué hay en “Me\u00a0trabé”',
  'Read it again, slowly': 'Leerlo otra vez, con calma',
  'Just look, nothing else': 'Solo mirar, nada más',

  // Widget preview
  'Step {0} of {1}': 'Paso {0} de {1}',
  'Your next step is ready': 'Tu siguiente paso está listo',
  'Small': 'Pequeño',
  'Step hidden': 'Paso oculto',

  // Sample data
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
  'Water the balcony plants': 'Regar las plantas del balcón',
  'Confirm the dentist': 'Confirmar la cita con el dentista',
  'Tomorrow': 'Mañana',
  'Pay rent': 'Pagar la renta',
  'Slides for the project review': 'Diapositivas para revisar el proyecto',
  'Learn to sharpen kitchen knives': 'Aprender a afilar cuchillos',
  'Sort the photo archive': 'Ordenar el archivo de fotos',
  'Fix the squeaky door': 'Arreglar la puerta que rechina',
  'Take out the trash': 'Sacar la basura',
  'Use the office template.': 'Usar la plantilla de la oficina.',
  'Gather this month’s numbers': 'Juntar los números del mes',
  'Write a rough draft': 'Hacer un borrador',
  'Rehearse it once': 'Ensayarla una vez',
  'Is the car insurance due this month?': '¿El seguro del auto vence este mes?',
  'Reply to Ana about Saturday': 'Responderle a Ana sobre el sábado',
  'Buy printer paper': 'Comprar papel para la impresora',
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
