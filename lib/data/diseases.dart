import '../models/disease.dart';

/// База болезней.
///
/// Распределение по регионам следует климату, при котором болезнь
/// срабатывает по показаниям датчиков. Болезни, которым нужна устойчивая
/// прохлада и сырость на улице, отмечены для прохладной влажной зоны;
/// остальные создают микроклимат теплицы и почвы, поэтому повсеместны.
///
/// Порядок условий задан так, как их читают датчики проекта:
/// почва (0-100%), температура (°C), влажность воздуха (0-100%).
final List<PlantDisease> kDiseasesDatabase = <PlantDisease>[
  PlantDisease(
    id: 'spider_mite',
    name: 'Паутинный клещ',
    summary: 'Сосущий вредитель, питается соком листьев.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Температура выше 26 °C при влажности воздуха ниже 45%',
    symptoms:
        'Светлые точки на листьях, тонкая паутина с нижней стороны листа, пожелтение краёв.',
    treatment:
        'Опрыскать акарицидом (Фитоверм) дважды с перерывом в 5 дней, поднять влажность воздуха до 60%.',
    prevention:
        'Опрыскивать листья водой в жару, убирать сухие листья, не допускать пыли на кроне.',
    oftenFollows: const <String>['chlorosis', 'powdery_mildew'],
    seasons: const <Season>[Season.spring, Season.summer],
    isConditionActive: (soil, temp, humidity) => temp > 26.0 && humidity < 45,
  ),
  PlantDisease(
    id: 'powdery_mildew',
    name: 'Мучнистая роса',
    summary: 'Грибковое заболевание листьев и побегов.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 70% при температуре 18-25 °C',
    symptoms:
        'Белый мучнистый налёт на верхней стороне листьев, позже он буреет.',
    treatment:
        'Удалить поражённые листья, обработать фунгицидом (Топаз или Скор) по инструкции.',
    prevention:
        'Проветривать теплицу, поливать под корень, не смачивать листья.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.summer, Season.autumn],
    isConditionActive: (soil, temp, humidity) =>
        humidity > 70 && temp >= 18.0 && temp <= 25.0,
  ),
  PlantDisease(
    id: 'downy_mildew',
    name: 'Ложная мучнистая роса',
    summary: 'Грибковая болезнь при прохладе и сырости.',
    regions: const <String>[
      'ru',
      'by',
      'ua',
      'ge',
      'am',
      'north_kz',
      'kostanay',
      'akmola',
      'abai',
      'east_kz',
      'zhetysu',
      'pavlodar',
    ],
    risk: RiskLevel.high,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 15-22 °C',
    symptoms:
        'Жёлтые пятна сверху листа и серый налёт с нижней стороны, лист засыхает.',
    treatment:
        'Срезать поражённые листья, обработать препаратом Ридомил Голд или Манкоцеб.',
    prevention:
        'Соблюдать севооборот, подсушивать верхний слой почвы, проветривать посадки.',
    oftenFollows: const <String>['late_blight', 'botrytis'],
    seasons: const <Season>[Season.spring, Season.autumn],
    isConditionActive: (soil, temp, humidity) =>
        humidity > 85 && temp >= 15.0 && temp <= 22.0,
  ),
  PlantDisease(
    id: 'root_rot',
    name: 'Корневая гниль',
    summary: 'Загнивает корень при переувлажнении.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Влажность почвы выше 82% при температуре ниже 20 °C',
    symptoms:
        'Пожелтение нижних листьев, увядание на влажной почве, тёмное основание стебля.',
    treatment:
        'Прекратить полив, просушить грунт, пролить Фитоспорином или Превикуром.',
    prevention:
        'Дренаж в горшке, полив после просыхания верхних 2-3 см грунта.',
    oftenFollows: const <String>['late_blight', 'verticillium'],
    seasons: const <Season>[Season.spring, Season.autumn],
    isConditionActive: (soil, temp, humidity) => soil > 82 && temp < 20.0,
  ),
  PlantDisease(
    id: 'late_blight',
    name: 'Фитофтороз',
    summary: 'Быстро развивается в сырое прохладное лето.',
    regions: const <String>[
      'ru',
      'by',
      'ua',
      'ge',
      'north_kz',
      'kostanay',
      'akmola',
      'abai',
      'east_kz',
      'zhetysu',
      'pavlodar',
    ],
    risk: RiskLevel.critical,
    triggerSummary: 'Влажность воздуха выше 80% при температуре ниже 19 °C',
    symptoms:
        'Бурые расплывчатые пятна по краям листьев с белым налётом с нижней стороны.',
    treatment:
        'Обработать медьсодержащим препаратом (Ордан, Бордоская жидкость), убрать сильно поражённые растения.',
    prevention:
        'Не сажать картофель и томаты рядом, убирать растительные остатки с грядки.',
    oftenFollows: const <String>['powdery_mildew', 'botrytis'],
    seasons: const <Season>[Season.summer, Season.autumn],
    isConditionActive: (soil, temp, humidity) => humidity > 80 && temp < 19.0,
  ),
  PlantDisease(
    id: 'early_blight',
    name: 'Альтернариоз',
    summary: 'Пятна на нижних листьях в сухую жаркую погоду.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность почвы ниже 40% при температуре выше 24 °C',
    symptoms:
        'Кольцевидные тёмно-бурые пятна, сухие листья опадают снизу вверх.',
    treatment:
        'Обработать фунгицидом (Квадрис, Танос), снять поражённые листья.',
    prevention:
        'Мульчировать почву, поливать вовремя, не загущать посадки.',
    oftenFollows: const <String>['powdery_mildew', 'chlorosis'],
    seasons: const <Season>[Season.summer],
    isConditionActive: (soil, temp, humidity) => soil < 40 && temp > 24.0,
  ),
  PlantDisease(
    id: 'chlorosis',
    name: 'Хлороз',
    summary: 'Нехватка железа или азота в щелочной почве.',
    regions: const <String>['world'],
    risk: RiskLevel.low,
    triggerSummary: 'Влажность почвы ниже 35% или жёсткая поливная вода',
    symptoms: 'Лист желтеет, а прожилки остаются зелёными.',
    treatment:
        'Подкормить хелатом железа по листу, выровнять полив до 55-70% влажности.',
    prevention:
        'Поливать отстоянной водой, проверять кислотность почвы раз в сезон.',
    oftenFollows: const <String>['root_rot', 'spider_mite'],
    seasons: const <Season>[Season.spring, Season.summer],
    isConditionActive: (soil, temp, humidity) => soil < 35,
  ),
  PlantDisease(
    id: 'aphids',
    name: 'Тля',
    summary: 'Колонии тли на молодых побегах и бутонах.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 60% при температуре 18-28 °C',
    symptoms:
        'Скрученные молодые листья, липкий налёт, мелкие насекомые на побегах.',
    treatment: 'Смыть водой, обработать инсектицидом (Актара, Биотлин).',
    prevention:
        'Осматривать побеги каждую неделю, убирать сорняки вокруг грядки.',
    oftenFollows: const <String>['powdery_mildew', 'mosaic'],
    seasons: const <Season>[Season.spring, Season.summer],
    isConditionActive: (soil, temp, humidity) =>
        humidity > 60 && temp >= 18.0 && temp <= 28.0,
  ),
  PlantDisease(
    id: 'whitefly',
    name: 'Белокрылка',
    summary: 'Мелкая белая мушка с нижней стороны листа.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Температура выше 26 °C при влажности воздуха выше 65%',
    symptoms:
        'Белые мошки при встряхивании растения, пожелтение листьев, серый налёт.',
    treatment:
        'Повесить жёлтые клейкие ловушки, обработать инсектицидом (Искра био, Конфидор).',
    prevention:
        'Осматривать рассаду, не ставить растения вплотную друг к другу.',
    oftenFollows: const <String>['mosaic', 'botrytis'],
    seasons: const <Season>[Season.summer, Season.autumn],
    isConditionActive: (soil, temp, humidity) => temp > 26.0 && humidity > 65,
  ),
  PlantDisease(
    id: 'botrytis',
    name: 'Серая гниль',
    summary: 'Грибок в закрытом и сыром пространстве.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary:
        'Влажность воздуха выше 85% при температуре 15-22 °C и влажности почвы выше 75%',
    symptoms:
        'Пушистый серый налёт на листьях и плодах, быстро вянут цветы.',
    treatment:
        'Вырезать поражённые части, обработать Фундазолом или Свитчем, проветривать.',
    prevention:
        'Убирать отмершие части, не загущать посадки, поливать утром.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.spring, Season.autumn],
    isConditionActive: (soil, temp, humidity) =>
        humidity > 85 && temp >= 15.0 && temp <= 22.0 && soil > 75,
  ),
  PlantDisease(
    id: 'verticillium',
    name: 'Вертициллёзное увядание',
    summary: 'Грибок живёт в почве и закупоривает сосуды растения.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Влажность почвы выше 78% при температуре выше 25 °C',
    symptoms:
        'Верхушка вянет на влажной почве, лист желтеет с одной стороны стебля.',
    treatment:
        'Лечения нет, растение убрать и заменить верхний слой грунта.',
    prevention:
        'Дезинфицировать грунт, не сажать паслёновые на одно место два года подряд.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.summer],
    isConditionActive: (soil, temp, humidity) => soil > 78 && temp > 25.0,
  ),
  PlantDisease(
    id: 'blossom_end_rot',
    name: 'Вершинная гниль',
    summary: 'Плоды гниют с конца из-за нехватки кальция.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность почвы ниже 45% при температуре выше 27 °C',
    symptoms:
        'Тёмное вдавленное пятно на конце плода, позже оно подсыхает.',
    treatment:
        'Подкормить кальциевой селитрой, выровнять полив, убрать повреждённые плоды.',
    prevention:
        'Поливать ровно и регулярно, не допускать резких перепадов влажности.',
    oftenFollows: const <String>['chlorosis'],
    seasons: const <Season>[Season.summer],
    isConditionActive: (soil, temp, humidity) => soil < 45 && temp > 27.0,
  ),
  PlantDisease(
    id: 'mosaic',
    name: 'Вирусная мозаика',
    summary: 'Вирус переносят тля и белокрылка, лечить его нельзя.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Влажность воздуха выше 65% при температуре 20-30 °C',
    symptoms:
        'Мозаичный рисунок на листьях, деформация листа, отставание в росте.',
    treatment:
        'Удалить растение и продезинфицировать инструмент, вылечить вирус нельзя.',
    prevention:
        'Бороться с тлёй и белокрылкой, протирать инструмент спиртом после работы.',
    oftenFollows: const <String>['chlorosis'],
    seasons: const <Season>[Season.spring, Season.summer],
    isConditionActive: (soil, temp, humidity) =>
        humidity > 65 && temp >= 20.0 && temp <= 30.0,
  ),
];

PlantDisease? diseaseById(String id) {
  for (final disease in kDiseasesDatabase) {
    if (disease.id == id) return disease;
  }
  return null;
}
