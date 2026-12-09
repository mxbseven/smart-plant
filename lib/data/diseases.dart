import '../models/disease.dart';
import '../models/trigger.dart';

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
    trigger: Trigger(tempMin: 26, humidityMax: 45),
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
    trigger: Trigger(humidityMin: 70, tempMin: 18, tempMax: 25),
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
    trigger: Trigger(humidityMin: 85, tempMin: 15, tempMax: 22),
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
    trigger: Trigger(soilMin: 82, tempMax: 20),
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
    trigger: Trigger(humidityMin: 80, tempMax: 19),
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
    trigger: Trigger(soilMax: 40, tempMin: 24),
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
    trigger: Trigger(soilMax: 35),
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
    trigger: Trigger(humidityMin: 60, tempMin: 18, tempMax: 28),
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
    trigger: Trigger(tempMin: 26, humidityMin: 65),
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
    trigger: Trigger(humidityMin: 85, tempMin: 15, tempMax: 22, soilMin: 75),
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
    trigger: Trigger(soilMin: 78, tempMin: 25),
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
    trigger: Trigger(soilMax: 45, tempMin: 27),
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
    trigger: Trigger(humidityMin: 65, tempMin: 20, tempMax: 30),
  ),
  PlantDisease(
    id: 'cladosporiosis',
    name: 'Кладоспориоз',
    summary: 'Бурая пятнистость листьев томата, любит сырой тепличный воздух.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Влажность воздуха выше 80% при температуре 20-26 °C',
    symptoms:
        'Бурые пятна с нижней стороны листа, сверху желтоватые размытые участки, лист сохнет.',
    treatment:
        'Обработать препаратом с медью, проветривать теплицу, удалить поражённые листья.',
    prevention:
        'Поливать под корень, не мочить листья, держать влажность воздуха ниже 80%.',
    oftenFollows: const <String>['botrytis'],
    seasons: const <Season>[Season.spring, Season.summer],
    trigger: Trigger(humidityMin: 80, tempMin: 20, tempMax: 26),
  ),
  PlantDisease(
    id: 'septoria',
    name: 'Септориоз листьев',
    summary: 'Пятнистость листьев, распространяется брызгами воды с почвы.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 80% при температуре 15-25 °C',
    symptoms:
        'Светлые пятна с тёмной каймой, пожелтение и опадение нижних листьев.',
    treatment:
        'Удалить поражённые листья, обработать фунгицидом дважды с перерывом в 10 дней.',
    prevention:
        'Мульчировать почву, поливать утром, не сажать растения слишком густо.',
    oftenFollows: const <String>['early_blight'],
    seasons: const <Season>[Season.spring, Season.summer],
    trigger: Trigger(humidityMin: 80, tempMin: 15, tempMax: 25),
  ),
  PlantDisease(
    id: 'anthracnose',
    name: 'Антракноз',
    summary: 'Пятнистость плодов и листьев, развивается на ранах и в сырости.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 22-30 °C',
    symptoms:
        'Вдавленные тёмные пятна на плодах, язвы на стеблях, листья буреют по краям.',
    treatment:
        'Удалить поражённые плоды, обработать контактным фунгицидом, подкормить калием.',
    prevention:
        'Не травмировать плоды, дезинфицировать инструмент, соблюдать вентиляцию.',
    oftenFollows: const <String>['botrytis'],
    seasons: const <Season>[Season.spring, Season.summer, Season.autumn],
    trigger: Trigger(humidityMin: 85, tempMin: 22, tempMax: 30),
  ),
  PlantDisease(
    id: 'bacterial_wilt',
    name: 'Бактериальная увядание',
    summary: 'Бактерия живёт в почве и закупоривает сосуды, растение вянет за дни.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Температура выше 25 °C при влажности воздуха выше 70%',
    symptoms:
        'Внезапное увядание полива, стебель тёмный у основания, на срезе мутная слизь.',
    treatment:
        'Выкопать и сжечь растение, обработать почву бактерицидом, инструмент продезинфицировать.',
    prevention:
        'Менять место посадки, не переувлажнять почву, брать семена у проверенных продавцов.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.summer],
    trigger: Trigger(tempMin: 25, humidityMin: 70),
  ),
  PlantDisease(
    id: 'sclerotinia',
    name: 'Склеротиниоз',
    summary: 'Белая гниль с белым налётом и чёрными склеротиями у корня.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 15-25 °C',
    symptoms:
        'Белый ватный налёт на стебле у почвы, стебель мягкий, плоды буреют и гниют.',
    treatment:
        'Удалить поражённые части, присыпать золой, обработать фунгицидом и подсушить почву.',
    prevention:
        'Не загущать посадки, проветривать, убирать растительные остатки осенью.',
    oftenFollows: const <String>['botrytis'],
    seasons: const <Season>[Season.spring, Season.autumn],
    trigger: Trigger(humidityMin: 85, tempMin: 15, tempMax: 25),
  ),
  PlantDisease(
    id: 'target_spot',
    name: 'Точечный некроз листа',
    summary: 'Концентрические пятна на листьях, очаги быстро сливаются.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 80% при температуре 20-28 °C',
    symptoms:
        'Пятна с концентрическими кругами, желтеющая ткань вокруг пятна, лист отмирает.',
    treatment:
        'Удалить поражённые листья, обработать фунгицидом, улучшить проветривание.',
    prevention:
        'Дезинфицировать почву перед посадкой, не поливать по листьям, чередовать культуры.',
    oftenFollows: const <String>['early_blight'],
    seasons: const <Season>[Season.summer, Season.autumn],
    trigger: Trigger(humidityMin: 80, tempMin: 20, tempMax: 28),
  ),
  PlantDisease(
    id: 'bacterial_spot',
    name: 'Бактериальная пятнистость',
    summary: 'Мелкие маслянистые пятна на листьях и плодах перца и томата.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 80% при температуре 24-32 °C',
    symptoms:
        'Мелкие тёмные пятна с жёлтой каймой, плоды деформируются, листья дырявятся.',
    treatment:
        'Обработать препаратом на основе меди, удалить тяжело поражённые листья.',
    prevention:
        'Не работать по влажным листьям, протравливать семена, менять место посадки.',
    oftenFollows: const <String>['early_blight'],
    seasons: const <Season>[Season.summer],
    trigger: Trigger(humidityMin: 80, tempMin: 24, tempMax: 32),
  ),
  PlantDisease(
    id: 'leaf_curl',
    name: 'Жёлтая курчавость листа',
    summary: 'Вирус переносят белокрылка и тля, листья мельчают и скручиваются.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Температура 18-32 °C при влажности воздуха выше 40%',
    symptoms:
        'Желтеющие скрученные листья, замедленный рост, цветоносы деформируются.',
    treatment:
        'Удалить поражённые растения, вылечить вирус нельзя, бороться с переносчиком.',
    prevention:
        'Сажать устойчивые сорта, ставить жёлтые ловушки, убирать сорняки вокруг теплицы.',
    oftenFollows: const <String>['whitefly'],
    seasons: const <Season>[Season.spring, Season.summer],
    trigger: Trigger(tempMin: 18, tempMax: 32, humidityMin: 40),
  ),
  PlantDisease(
    id: 'damping_off',
    name: 'Чёрная ножка',
    summary: 'Гниль основания стебля у всходов, погибают за несколько дней.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 15-24 °C',
    symptoms:
        'Тонкий стебель у почвы буреет и истончается, всход падает, не успев вытянуться.',
    treatment:
        'Убрать поражённые всходы, подсыпать сухой песок или золу, снизить полив.',
    prevention:
        'Протравливать семена, поливать редко, проветривать и не загущать посевы.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.spring],
    trigger: Trigger(humidityMin: 85, tempMin: 15, tempMax: 24),
  ),
  PlantDisease(
    id: 'rust',
    name: 'Ржавчина листа',
    summary: 'Оранжевые споры на нижней стороне листа, очаги растут при росе.',
    regions: const <String>['world'],
    risk: RiskLevel.medium,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 15-25 °C',
    symptoms:
        'Оранжевые бугорки на нижней стороне листа, сверху желтоватые пятна, лист сохнет.',
    treatment:
        'Удалить поражённые листья, обработать фунгицидом, подкормить фосфором и калием.',
    prevention:
        'Не поливать по листьям, убирать растительные остатки, сажать в проветриваемое место.',
    oftenFollows: const <String>['powdery_mildew'],
    seasons: const <Season>[Season.spring, Season.summer],
    trigger: Trigger(humidityMin: 85, tempMin: 15, tempMax: 25),
  ),
  PlantDisease(
    id: 'root_knot',
    name: 'Зудневая нематода',
    summary: 'Микроскопический червь в почве, вызывает узлы на корнях.',
    regions: const <String>['world'],
    risk: RiskLevel.high,
    triggerSummary: 'Температура почвы 20-32 °C при влажности от 50%',
    symptoms:
        'Вялость растения при влажной почве, корни с узлами и утолщениями, отставание в росте.',
    treatment:
        'Удалить растения с корнями, пролечить почву нематоцидом, сменить грунт в контейнерах.',
    prevention:
        'Прогревать почву, сажать бархатцы-сидераты, не переносить заражённую землю на грядки.',
    oftenFollows: const <String>['root_rot'],
    seasons: const <Season>[Season.summer],
    trigger: Trigger(soilMin: 50, tempMin: 20, tempMax: 32),
  ),
  PlantDisease(
    id: 'southern_blight',
    name: 'Южная гниль',
    summary: 'Почвенный гриб, выжигает основание стебля в жару и сырости.',
    regions: const <String>['world'],
    risk: RiskLevel.critical,
    triggerSummary: 'Влажность воздуха выше 85% при температуре 25-35 °C',
    symptoms:
        'Бурый налёт у основания стебля, плоды сопревают у почвы, растение быстро гибнет.',
    treatment:
        'Выкопать и сжечь растение, пролечить почву, обработать основание стебля фунгицидом.',
    prevention:
        'Не загущать посадки, мульчировать, менять место посадки и дезинфицировать инструмент.',
    oftenFollows: const <String>['botrytis'],
    seasons: const <Season>[Season.summer],
    trigger: Trigger(humidityMin: 85, tempMin: 25, tempMax: 35),
  ),
];

PlantDisease? diseaseById(String id) {
  for (final disease in kDiseasesDatabase) {
    if (disease.id == id) return disease;
  }
  return null;
}
