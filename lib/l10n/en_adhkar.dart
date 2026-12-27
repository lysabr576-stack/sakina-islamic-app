// ترجمة الأذكار والنطق اللاتيني (الوضع الإنجليزي فقط).
import 'lang.dart';

/// النطق اللاتيني للنص العربي لكل ذكر (المفتاح: معرّف الذكر).
const Map<String, String> kEnZikrTranslit = {
  'morning_1':
      'Allahu laa ilaaha illa huwal-Hayyul-Qayyoom. Laa ta\'khudhuhu sinatun wa laa nawm. Lahu maa fis-samaawaati wa maa fil-ard. Man dhal-ladhee yashfa\'u \'indahu illaa bi-idhnih. Ya\'lamu maa bayna aydeehim wa maa khalfahum, wa laa yuheetoona bi-shay\'in min \'ilmihi illaa bimaa shaa\'. Wasi\'a kursiyyuhus-samaawaati wal-ard, wa laa ya\'ooduhu hifzuhumaa, wa huwal-\'Aliyyul-\'Azeem.',
  'morning_2':
      'Bismillaahir-Rahmaanir-Raheem. Qul huwal-Laahu Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakun lahu kufuwan ahad.',
  'morning_3':
      'Bismillaahir-Rahmaanir-Raheem. Qul a\'oodhu bi-Rabbil-falaq. Min sharri maa khalaq. Wa min sharri ghaasiqin idhaa waqab. Wa min sharrin-naffaathaati fil-\'uqad. Wa min sharri haasidin idhaa hasad.',
  'morning_4':
      'Bismillaahir-Rahmaanir-Raheem. Qul a\'oodhu bi-Rabbin-naas. Malikin-naas. Ilaahin-naas. Min sharril-waswaasil-khannaas. Alladhee yuwaswisu fee sudoorin-naas. Minal-jinnati wan-naas.',
  'morning_5':
      'Asbahnaa wa asbahal-mulku lillaah, walhamdu lillaah, laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer. Rabbi as\'aluka khayra maa fee haadhal-yawmi wa khayra maa ba\'dah, wa a\'oodhu bika min sharri maa fee haadhal-yawmi wa sharri maa ba\'dah. Rabbi a\'oodhu bika minal-kasali wa soo\'il-kibar, Rabbi a\'oodhu bika min \'adhaabin fin-naari wa \'adhaabin fil-qabr.',
  'morning_6':
      'Allaahumma anta Rabbee laa ilaaha illaa ant. Khalaqtanee wa ana \'abduk, wa ana \'alaa \'ahdika wa wa\'dika mastata\'t. A\'oodhu bika min sharri maa sana\'t. Aboo\'u laka bini\'matika \'alayy, wa aboo\'u bidhanbee faghfir lee, fa-innahu laa yaghfirudh-dhunooba illaa ant.',
  'morning_7':
      'Radeetu billaahi Rabbaa, wa bil-Islaami deenaa, wa bi-Muhammadin sallallaahu \'alayhi wa sallama nabiyyaa.',
  'morning_8':
      'Allaahumma innee asbahtu ushhiduk, wa ushhidu hamalata \'arshik, wa malaa\'ikataka, wa jamee\'a khalqik, annaka antallaahu laa ilaaha illaa anta wahdaka laa shareeka lak, wa anna Muhammadan \'abduka wa rasooluk.',
  'morning_9':
      'Allaahumma maa asbaha bee min ni\'matin aw bi-ahadin min khalqik, faminka wahdaka laa shareeka lak, falakal-hamdu wa lakash-shukr.',
  'morning_10':
      'Hasbiyallaahu laa ilaaha illaa huw, \'alayhi tawakkaltu, wa huwa Rabbul-\'arshil-\'azeem.',
  'morning_11':
      'Bismillaahil-ladhee laa yadurru ma\'asmihi shay\'un fil-ardi wa laa fis-samaa\', wa huwas-Samee\'ul-\'Aleem.',
  'morning_12':
      'Allaahumma bika asbahnaa, wa bika amsaynaa, wa bika nahyaa, wa bika namootu, wa ilaykan-nushoor.',
  'morning_13':
      'Asbahnaa \'alaa fitratil-Islaam, wa \'alaa kalimatil-ikhlaas, wa \'alaa deeni nabiyyinaa Muhammadin sallallaahu \'alayhi wa sallam, wa \'alaa millati abeenaa Ibraaheema haneefan musliman wa maa kaana minal-mushrikeen.',
  'morning_14':
      'Subhaanallaahi wa bihamdih, \'adada khalqih, wa ridaa nafsih, wa zinata \'arshih, wa midaada kalimaatih.',
  'morning_15':
      'Allaahumma \'aafinee fee badanee, Allaahumma \'aafinee fee sam\'ee, Allaahumma \'aafinee fee basaree, laa ilaaha illaa ant.',
  'morning_16':
      'Allaahumma innee a\'oodhu bika minal-kufri wal-faqr, wa a\'oodhu bika min \'adhaabil-qabr, laa ilaaha illaa ant.',
  'morning_17':
      'Allaahumma innee as\'alukal-\'afwa wal-\'aafiyata fid-dunyaa wal-aakhirah. Allaahumma innee as\'alukal-\'afwa wal-\'aafiyata fee deenee wa dunyaaya wa ahlee wa maalee. Allaahummas-tur \'awraatee wa aamin raw\'aatee, wahfaznee min bayni yadayya wa min khalfee wa \'an yameenee wa \'an shimaalee wa min fawqee, wa a\'oodhu bi-\'azamatika an ughtaala min tahtee.',
  'morning_18':
      'Yaa Hayyu yaa Qayyoomu, birahmatika astagheeth, aslih lee sha\'nee kullah, wa laa takilnee ilaa nafsee tarfata \'ayn.',
  'morning_19':
      'Asbahnaa wa asbahal-mulku lillaahi Rabbil-\'aalameen. Allaahumma innee as\'aluka khayra haadhal-yawm: fathahu, wa nasrahu, wa noorahu, wa barakatahu, wa hudaah, wa a\'oodhu bika min sharri maa feehi wa sharri maa ba\'dah.',
  'morning_20':
      'Allaahumma \'aalimal-ghaybi wash-shahaadah, faatiras-samaawaati wal-ard, Rabba kulli shay\'in wa maleekah. Ashhadu an laa ilaaha illaa ant. A\'oodhu bika min sharri nafsee wa min sharrish-shaytaani wa shirkih, wa an aqtarifa \'alaa nafsee soo\'an aw ajurrahu ilaa muslim.',
  'morning_21':
      'A\'oodhu bikalimaatillaahit-taammaati min sharri maa khalaq.',
  'morning_22':
      'Allaahumma salli wa sallim wa baarik \'alaa nabiyyinaa Muhammad.',
  'morning_23':
      'Allaahumma innaa na\'oodhu bika min an nushrika bika shay\'an na\'lamuh, wa nastaghfiruka limaa laa na\'lamuh.',
  'morning_24':
      'Allaahumma innee a\'oodhu bika minal-hammi wal-hazan, wa a\'oodhu bika minal-\'ajzi wal-kasal, wa a\'oodhu bika minal-jubni wal-bukhl, wa a\'oodhu bika min ghalabatid-dayni wa qahrir-rijaal.',
  'morning_25':
      'Astaghfirullaahal-\'Azeemal-ladhee laa ilaaha illaa huwal-Hayyul-Qayyoomu wa atoobu ilayh.',
  'morning_26':
      'Yaa Rabbi, lakal-hamdu kamaa yanbaghee lijalaali wajhika wa li\'azeemi sultaanik.',
  'morning_27':
      'Allaahumma innee as\'aluka \'ilman naafi\'aa, wa rizqan tayyibaa, wa \'amalan mutaqabbalaa.',
  'morning_28':
      'Allaahumma anta Rabbee laa ilaaha illaa ant, \'alayka tawakkaltu, wa anta Rabbul-\'arshil-\'azeem. Maa shaa\'allaahu kaan, wa maa lam yasha\' lam yakun, wa laa hawla wa laa quwwata illaa billaahil-\'Aliyyil-\'Azeem. A\'lamu annallaaha \'alaa kulli shay\'in qadeer, wa annallaaha qad ahaata bikulli shay\'in \'ilmaa. Allaahumma innee a\'oodhu bika min sharri nafsee, wa min sharri kulli daabbatin anta aakhidhun binaasiyatihaa, inna Rabbee \'alaa siraatin mustaqeem.',
  'morning_29':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamd, wa huwa \'alaa kulli shay\'in qadeer.',
  'morning_30':
      'Subhaanallaahi wa bihamdih.',
  'morning_31':
      'Astaghfirullaaha wa atoobu ilayh.',
  'evening_1':
      'Bismillaahil-ladhee laa yadurru ma\'asmihi shay\'un fil-ardi wa laa fis-samaa\', wa huwas-Samee\'ul-\'Aleem.',
  'evening_2':
      'Radeetu billaahi Rabbaa, wa bil-Islaami deenaa, wa bi-Muhammadin sallallaahu \'alayhi wa sallama nabiyyaa.',
  'evening_3':
      'Allaahumma bika amsaynaa, wa bika asbahnaa, wa bika nahyaa, wa bika namootu, wa ilaykal-maseer.',
  'evening_4':
      'Subhaanallaahi wa bihamdih.',
  'evening_5':
      'Subhaanallaahi wa bihamdih, \'adada khalqih, wa ridaa nafsih, wa zinata \'arshih, wa midaada kalimaatih.',
  'evening_6':
      'Allaahumma innee amsaytu ushhiduk, wa ushhidu hamalata \'arshik, wa malaa\'ikataka, wa jamee\'a khalqik: annaka antallaahu laa ilaaha illaa ant, wa anna Muhammadan \'abduka wa rasooluk.',
  'evening_7':
      'Allaahumma salli wa sallim wa baarik \'alaa nabiyyinaa Muhammad.',
  'evening_8':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamd, wa huwa \'alaa kulli shay\'in qadeer.',
  'evening_9':
      'Amsaynaa \'alaa fitratil-Islaam, wa \'alaa kalimatil-ikhlaas, wa \'alaa deeni nabiyyinaa Muhammadin sallallaahu \'alayhi wa sallam, wa \'alaa millati abeenaa Ibraaheema haneefan musliman wa maa kaana minal-mushrikeen.',
  'evening_10':
      'Allaahumma maa amsaa bee min ni\'matin aw bi-ahadin min khalqik, faminka wahdaka laa shareeka lak, falakal-hamdu wa lakash-shukr.',
  'evening_11':
      'Allaahumma \'aafinee fee badanee, Allaahumma \'aafinee fee sam\'ee, Allaahumma \'aafinee fee basaree, laa ilaaha illaa ant. Allaahumma innee a\'oodhu bika minal-kufri wal-faqr. Allaahumma innee a\'oodhu bika min \'adhaabil-qabr, laa ilaaha illaa ant.',
  'evening_12':
      'Allaahumma innaa na\'oodhu bika min an nushrika bika shay\'an na\'lamuh, wa nastaghfiruka limaa laa na\'lamuh.',
  'evening_13':
      'Astaghfirullaahal-\'Azeemal-ladhee laa ilaaha illaa huwal-Hayyul-Qayyoomu wa atoobu ilayh.',
  'evening_15':
      'Yaa Hayyu yaa Qayyoomu, birahmatika astagheeth, aslih lee sha\'nee kullah, wa laa takilnee ilaa nafsee tarfata \'ayn.',
  'evening_16':
      'Allaahumma \'aalimal-ghaybi wash-shahaadah, faatiras-samaawaati wal-ard, Rabba kulli shay\'in wa maleekah. Ashhadu an laa ilaaha illaa ant. A\'oodhu bika min sharri nafsee wa sharrish-shaytaani wa shirkih.',
  'evening_17':
      'Allaahumma faatiras-samaawaati wal-ard, \'aalimal-ghaybi wash-shahaadah, laa ilaaha illaa anta Rabba kulli shay\'in wa maleekah. A\'oodhu bika min sharri nafsee wa min sharrish-shaytaani wa shirkih, wa an aqtarifa \'alaa nafsee soo\'an aw ajurrahu ilaa muslim.',
  'evening_18':
      'Allaahumma innee a\'oodhu bika minal-hammi wal-hazan, wal-\'ajzi wal-kasal, wal-bukhli wal-jubn, wa dala\'id-dayni wa ghalabatir-rijaal.',
  'evening_19':
      'A\'oodhu bikalimaatillaahit-taammaati min sharri maa khalaq.',
  'evening_20':
      'Allaahumma innee as\'alukal-\'afwa wal-\'aafiyata fid-dunyaa wal-aakhirah. Allaahumma innee as\'alukal-\'afwa wal-\'aafiyata fee deenee wa dunyaaya wa ahlee wa maalee. Allaahummas-tur \'awraatee, wa aamin raw\'aatee, wahfaznee min bayni yadayya wa min khalfee wa \'an yameenee wa \'an shimaalee wa min fawqee, wa a\'oodhu bi-\'azamatika an ughtaala min tahtee.',
  'evening_21':
      'Amsaynaa wa amsal-mulku lillaah, walhamdu lillaah, laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer. Rabbi as\'aluka khayra maa fee haadhihil-laylati wa khayra maa ba\'dahaa, wa a\'oodhu bika min sharri maa fee haadhihil-laylati wa sharri maa ba\'dahaa. Rabbi a\'oodhu bika minal-kasali wa soo\'il-kibar, Rabbi a\'oodhu bika min \'adhaabin fin-naari wa \'adhaabin fil-qabr.',
  'evening_22':
      'Allaahumma anta Rabbee laa ilaaha illaa ant. Khalaqtanee wa ana \'abduk, wa ana \'alaa \'ahdika wa wa\'dika mastata\'t. A\'oodhu bika min sharri maa sana\'t. Aboo\'u laka bini\'matika \'alayy, wa aboo\'u laka bidhanbee faghfir lee, fa-innahu laa yaghfirudh-dhunooba illaa ant.',
  'evening_23':
      'Allaahumma innee as\'aluka khayra haadhihil-layla: fathahaa, wa nasrahaa, wa noorahaa, wa barakatahaa, wa hudaahaa, wa a\'oodhu bika min sharri maa feehaa wa sharri maa ba\'dahaa.',
  'evening_24':
      'Aamanar-Rasoolu bimaa unzila ilayhi min Rabbihi wal-mu\'minoon. Kullun aamana billaahi wa malaa\'ikatihi wa kutubihi wa rusulih. Laa nufarriqu bayna ahadin min rusulih. Wa qaaloo sami\'naa wa ata\'naa, ghufraanaka Rabbanaa wa ilaykal-maseer. Laa yukallifullaahu nafsan illaa wus\'ahaa. Lahaa maa kasabat wa \'alayhaa maktasabat. Rabbanaa laa tu\'aakhidhnaa in naseenaa aw akhta\'naa. Rabbanaa wa laa tahmil \'alaynaa isran kamaa hamaltahu \'alal-ladheena min qablinaa. Rabbanaa wa laa tuhammilnaa maa laa taaqata lanaa bih. Wa\'fu \'annaa waghfir lanaa warhamnaa. Anta mawlaanaa fansurnaa \'alal-qawmil-kaafireen.',
  'evening_25':
      'Allahu laa ilaaha illa huwal-Hayyul-Qayyoom. Laa ta\'khudhuhu sinatun wa laa nawm. Lahu maa fis-samaawaati wa maa fil-ard. Man dhal-ladhee yashfa\'u \'indahu illaa bi-idhnih. Ya\'lamu maa bayna aydeehim wa maa khalfahum, wa laa yuheetoona bi-shay\'in min \'ilmihi illaa bimaa shaa\'. Wasi\'a kursiyyuhus-samaawaati wal-ard, wa laa ya\'ooduhu hifzuhumaa, wa huwal-\'Aliyyul-\'Azeem.',
  'evening_27':
      'Allaahumma innee as\'aluka minal-khayri kullihi, \'aajilihi wa aajilih, maa \'alimtu minhu wa maa lam a\'lam. Wa a\'oodhu bika minash-sharri kullihi, \'aajilihi wa aajilih, maa \'alimtu minhu wa maa lam a\'lam. Allaahumma innee as\'aluka min khayri maa sa\'alaka \'abduka wa nabiyyuk, wa a\'oodhu bika min sharri maa \'aadha bihi \'abduka wa nabiyyuk. Wa as\'alukal-jannata wa maa qarraba ilayhaa min qawlin wa \'amal, wa a\'oodhu bika minan-naari wa maa qarraba ilayhaa min qawlin wa \'amal, wa as\'aluka an taj\'ala kulla qadaa\'in qadaytahu lee khayraa.',
  'evening_28':
      'Allaahumma innee \'abduk, wabnu \'abdik, wabnu amatik. Naasiyatee biyadik, maadin fiyya hukmuk, \'adlun fiyya qadaa\'uk. As\'aluka bikulli ismin huwa lak, sammayta bihi nafsak, aw anzaltahu fee kitaabik, aw \'allamtahu ahadan min khalqik, awis-ta\'tharta bihi fee \'ilmil-ghaybi \'indak, an taj\'alal-Qur\'aana rabee\'a qalbee, wa noora sadree, wa jalaa\'a huznee, wa dhahaaba hammee.',
  'evening_29':
      'Allaahumma innee as\'aluka min khayri maa sa\'alaka minhu nabiyyuka Muhammadun sallallaahu \'alayhi wa sallam, wa a\'oodhu bika min sharri mastaa\'aadha minhu nabiyyuka Muhammadun sallallaahu \'alayhi wa sallam, wa antal-musta\'aanu wa \'alaykal-balaagh, wa laa hawla wa laa quwwata illaa billaah.',
  'evening_30':
      'Yaa Rabbi fee haadhal-masaa\'i nas\'aluka jamee\'ar-rahmati wal-maghfirah. Aslih dhurriyyaatinaa wa niyyaatinaa, wa allif bayna quloobinaa, wastur \'awraatinaa, wa farrij humoomanaa, washfi mardaanaa, warham mawtaanaa, wa a\'izza deenanaa, wa wassi\' arzaaqanaa, wa mudda fee aajaalinaa \'alaa sihhatin wa \'aafiyatin wa taa\'atin wa \'amalin saalih, waj\'al quboora amwaatinaa rawdatan min riyaadil-jannah.',
  'evening_31':
      'Allaahumma anta Rabbee laa ilaaha illaa ant, \'alayka tawakkaltu, wa anta Rabbul-\'arshil-\'azeem. Maa shaa\'allaahu kaan, wa maa lam yasha\' lam yakun, wa laa hawla wa laa quwwata illaa billaahil-\'Aliyyil-\'Azeem. A\'lamu annallaaha \'alaa kulli shay\'in qadeer, wa annallaaha qad ahaata bikulli shay\'in \'ilmaa. Allaahumma innee a\'oodhu bika min sharri nafsee, wa min sharri kulli daabbatin anta aakhidhun binaasiyatihaa, inna Rabbee \'alaa siraatin mustaqeem.',
  'evening_32':
      'Allaahumma Rabbas-samaawaatis-sab\'i wa maa azallat, wa Rabbal-aradeena wa maa aqallat, wa Rabbash-shayaateeni wa maa adallat, kun lee jaaran min khalqika kullihim jamee\'an, an yafruta \'alayya ahadun minhum aw yabghiya \'alayy. \'Azza jaaruk, wa jalla thanaa\'uk, wa laa ilaaha ghayruk, wa laa ilaaha illaa ant.',
  'evening_33':
      'A\'oodhu bikalimaatillaahit-taammati min ghadabihi wa \'iqaabih, wa sharri \'ibaadih, wa min hamazaatish-shayaateeni wa an yahduroon.',
  'sleep_1':
      'Allaahumma bismika amootu wa ahyaa.',
  'sleep_2':
      'Allaahumma anta khalaqta nafsee wa anta tawaffaahaa, laka mamaatuhaa wa mahyaahaa. Allaahumma in tawaffaytahaa faghfir lahaa, wa in ahyaytahaa fahfazhaa. Allaahumma innee as\'alukal-\'aafiyah.',
  'sleep_3':
      'Allaahumma Rabbas-samaawaati wa Rabbal-ard, wa Rabbal-\'arshil-\'azeem. Rabbanaa wa Rabba kulli shay\'in, faaliqal-habbi wan-nawaa, wa munzilat-Tawraati wal-Injeeli wal-Furqaan. A\'oodhu bika min sharri kulli shay\'in anta aakhidhun binaasiyatih. Antal-Awwalu falaysa qablaka shay\', wa antal-Aakhiru falaysa ba\'daka shay\', wa antaz-Zaahiru falaysa fawqaka shay\', wa antal-Baatinu falaysa doonaka shay\'. Iqdi \'annad-dayna wa aghninaa minal-faqr.',
  'sleep_4':
      'Allaahumma innee a\'oodhu biwajhikal-kareem, wa kalimaatikat-taammah, min sharri maa anta aakhidhun binaasiyatih. Allaahumma anta takshiful-maghrama wal-ma\'tham. Allaahumma laa yuhzamu junduk, wa laa yukhlafu wa\'duk, wa laa yanfa\'u dhal-jaddi minkal-jadd. Subhaanaka wa bihamdik.',
  'sleep_5':
      'Bismika Rabbee wada\'tu janbee, wa bika arfa\'uh. In amsakta nafsee farhamhaa, wa in arsaltahaa fahfazhaa bimaa tahfazu bihi \'ibaadakas-saaliheen.',
  'sleep_6':
      'Alhamdu lillaahil-ladhee at\'amanaa wa saqaanaa, wa kafaanaa wa aawaanaa, fakam mimman laa kaafiya lahu wa laa mu\'wee.',
  'sleep_7':
      'Allaahumma qinee \'adhaabaka yawma tab\'athu \'ibaadak.',
  'sleep_8':
      'Subhaanallaah (33 times). Alhamdu lillaah (33 times). Allaahu akbar (34 times).',
  'sleep_9':
      'Allaahumma innee aslamtu nafsee ilayk, wa wajjahtu wajhee ilayk, wa alja\'tu zahree ilayk, wa fawwadtu amree ilayk, raghbatan wa rahbatan ilayk. Laa malja\'a wa laa manjaa minka illaa ilayk. Aamantu bikitaabikal-ladhee anzalt, wa nabiyyikal-ladhee arsalt.',
  'sleep_10':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer. Alhamdu lillaah, wa subhaanallaah, wa laa ilaaha illallaah, wallaahu akbar, wa laa hawla wa laa quwwata illaa billaah.',
  'sleep_11':
      'Qul huwal-Laahu Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakun lahu kufuwan ahad.',
  'sleep_12':
      'Qul a\'oodhu bi-Rabbil-falaq. Min sharri maa khalaq. Wa min sharri ghaasiqin idhaa waqab. Wa min sharrin-naffaathaati fil-\'uqad. Wa min sharri haasidin idhaa hasad.',
  'sleep_13':
      'Qul a\'oodhu bi-Rabbin-naas. Malikin-naas. Ilaahin-naas. Min sharril-waswaasil-khannaas. Alladhee yuwaswisu fee sudoorin-naas. Minal-jinnati wan-naas.',
  'sleep_14':
      'Qul yaa ayyuhal-kaafiroon. Laa a\'budu maa ta\'budoon. Wa laa antum \'aabidoona maa a\'bud. Wa laa ana \'aabidun maa \'abattum. Wa laa antum \'aabidoona maa a\'bud. Lakum deenukum wa liya deen.',
  'sleep_15':
      'Allahu laa ilaaha illa huwal-Hayyul-Qayyoom. Laa ta\'khudhuhu sinatun wa laa nawm. Lahu maa fis-samaawaati wa maa fil-ard. Man dhal-ladhee yashfa\'u \'indahu illaa bi-idhnih. Ya\'lamu maa bayna aydeehim wa maa khalfahum, wa laa yuheetoona bi-shay\'in min \'ilmihi illaa bimaa shaa\'. Wasi\'a kursiyyuhus-samaawaati wal-ard, wa laa ya\'ooduhu hifzuhumaa, wa huwal-\'Aliyyul-\'Azeem.',
  'sleep_16':
      'Aamanar-Rasoolu bimaa unzila ilayhi min Rabbihi wal-mu\'minoon. Kullun aamana billaahi wa malaa\'ikatihi wa kutubihi wa rusulih. Laa nufarriqu bayna ahadin min rusulih. Wa qaaloo sami\'naa wa ata\'naa, ghufraanaka Rabbanaa wa ilaykal-maseer. Laa yukallifullaahu nafsan illaa wus\'ahaa. Lahaa maa kasabat wa \'alayhaa maktasabat. Rabbanaa laa tu\'aakhidhnaa in naseenaa aw akhta\'naa. Rabbanaa wa laa tahmil \'alaynaa isran kamaa hamaltahu \'alal-ladheena min qablinaa. Rabbanaa wa laa tuhammilnaa maa laa taaqata lanaa bih. Wa\'fu \'annaa waghfir lanaa warhamnaa. Anta mawlaanaa fansurnaa \'alal-qawmil-kaafireen.',
  'sleep_17':
      'Laa ilaaha illallaahul-Waahidul-Qahhaar, Rabbus-samaawaati wal-ardi wa maa baynahumal-\'Azeezul-Ghaffaar.',
  'sleep_18':
      'Alhamdu lillaahil-ladhee ahyaanaa ba\'da maa amaatanaa, wa ilayhin-nushoor.',
  'sleep_19':
      'Allaahumma laa ilaaha illaa anta subhaanak. Allaahumma astaghfiruka lidhanbee wa as\'aluka rahmatak. Allaahumma zidnee \'ilmaa, wa laa tuzigh qalbee ba\'da idh hadaytanee, wa hab lee min ladunka rahmah, innaka antal-Wahhaab.',
  'sleep_20':
      'A\'oodhu bikalimaatillaahit-taammaati min ghadabihi wa \'iqaabih, wa sharri \'ibaadih, wa min hamazaatish-shayaateeni wa an yahduroon.',
  'sleep_21':
      'Allaahumma Rabbas-samaawaatis-sab\'i wa maa azallat, wa Rabbal-aradeena wa maa aqallat, wa Rabbash-shayaateeni wa maa adallat, kun lee jaaran min sharri khalqika ajma\'een, an yafruta \'alayya ahadun minhum aw yatghaa. \'Azza jaaruk, wa tabaaraka ismuk.',
  'prayer_1':
      'Astaghfirullaah.',
  'prayer_2':
      'Allaahumma antas-salaam, wa minkas-salaam, tabaarakta yaa dhal-jalaali wal-ikraam.',
  'prayer_3':
      'Allaahumma laa maani\'a limaa a\'tayt, wa laa mu\'tiya limaa mana\'t, wa laa yanfa\'u dhal-jaddi minkal-jadd.',
  'prayer_4':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer. Laa hawla wa laa quwwata illaa billaah. Laa ilaaha illallaahu wa laa na\'budu illaa iyyaah. Lahun-ni\'matu wa lahul-fadlu wa lahuth-thanaa\'ul-hasan. Laa ilaaha illallaahu mukhliseena lahud-deena wa law karihal-kaafiroon.',
  'prayer_5':
      'Subhaanallaah.',
  'prayer_6':
      'Alhamdu lillaah.',
  'prayer_7':
      'Allaahu akbar.',
  'prayer_8':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer.',
  'prayer_13':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamd, yuhyee wa yumeetu wa huwa \'alaa kulli shay\'in qadeer.',
  'ramadan_1':
      'Rabbanaa aatinaa fid-dunyaa hasanatan wa fil-aakhirati hasanatan wa qinaa \'adhaaban-naar.',
  'ramadan_2':
      'Rabbish-rah lee sadree wa yassir lee amree.',
  'ramadan_3':
      'Allaahumma a\'innee \'alaa dhikrika wa shukrika wa husni \'ibaadatik.',
  'ramadan_4':
      'Allaahumma taqabbal siyaamee wa qiyaamee waghfir dhanbee.',
  'wake_1':
      'Alhamdu lillaahil-ladhee ahyaanaa ba\'da maa amaatanaa wa ilayhin-nushoor.',
  'wake_2':
      'Laa ilaaha illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa huwa \'alaa kulli shay\'in qadeer, subhaanallaah, walhamdu lillaah, wa laa ilaaha illallaah, wallaahu akbar, wa laa hawla wa laa quwwata illaa billaah. Thumma qaal: Allaahummaghfir lee.',
  'opening_1':
      'Subhaanakal-laahumma wa bihamdik, wa tabaarakasmuk, wa ta\'aalaa jadduk, wa laa ilaaha ghayruk.',
  'opening_2':
      'Allaahumma baa\'id baynee wa bayna khataayaaya kamaa baa\'adta baynal-mashriqi wal-maghrib. Allaahumma naqqinee min khataayaaya kamaa yunaqqath-thawbul-abyadu minad-danas.',
  'tashahhud_1':
      'At-tahiyyaatu lillaahi was-salawaatu wat-tayyibaat. As-salaamu \'alayka ayyuhan-nabiyyu wa rahmatullaahi wa barakaatuh. As-salaamu \'alaynaa wa \'alaa \'ibaadillaahis-saaliheen. Ash-hadu allaa ilaaha illallaah, wa ash-hadu anna Muhammadan \'abduhu wa rasooluh.',
  'tashahhud_2':
      'Allaahumma salli \'alaa Muhammadin wa \'alaa aali Muhammad, kamaa sallayta \'alaa Ibraaheema wa \'alaa aali Ibraaheem, innaka Hameedun Majeed. Wa baarik \'alaa Muhammadin wa \'alaa aali Muhammad, kamaa baarakta \'alaa Ibraaheema wa \'alaa aali Ibraaheem, innaka Hameedun Majeed.',
  'ruku_1':
      'Subhaana Rabbiyal-\'Azeem.',
  'ruku_2':
      'Subhaanakal-laahumma Rabbanaa wa bihamdik, Allaahummaghfir lee.',
  'sujood_1':
      'Subhaana Rabbiyal-A\'laa.',
  'sujood_2':
      'Subhaanakal-laahumma Rabbanaa wa bihamdik, Allaahummaghfir lee.',
  'between_sujood_1':
      'Rabbighfir lee, Rabbighfir lee.',
  'between_sujood_2':
      'Allaahummaghfir lee, warhamnee, wahdinee, wajburnee, wa \'aafinee, warzuqnee.',
  'athan_2':
      'Allaahumma Rabba haadhihid-da\'watit-taammati was-salaatil-qaa\'imah, aati Muhammadanil-waseelata wal-fadeelah, wab\'athhu maqaamam mahmoodanil-ladhee wa\'adtah.',
  'enter_mosque_1':
      'Bismillaah, was-salaatu was-salaamu \'alaa rasoolillaah. Allaahummaftah lee abwaaba rahmatik.',
  'leave_mosque_1':
      'Bismillaah, was-salaatu was-salaamu \'alaa rasoolillaah. Allaahumma innee as\'aluka min fadlik.',
  'before_wudu_1':
      'Bismillaah.',
  'after_wudu_1':
      'Ash-hadu allaa ilaaha illallaahu wahdahu laa shareeka lah, wa ash-hadu anna Muhammadan \'abduhu wa rasooluh.',
  'after_wudu_2':
      'Allaahummaaj\'alnee minat-tawwaabeen, waj\'alnee minal-mutatahhireen.',
  'food_1':
      'Bismillaah.',
  'food_2':
      'Alhamdu lillaahil-ladhee at\'amanee haadhaa wa razaqaneehi min ghayri hawlin minnee wa laa quwwah.',
  'istikharah_1':
      'Allaahumma innee astakheeruka bi\'ilmik, wa astaqdiruka biqudratik, wa as\'aluka min fadlikal-\'azeem, fa-innaka taqdiru wa laa aqdir, wa ta\'lamu wa laa a\'lam, wa anta \'allaamul-ghuyoob.',
  'enter_home_1':
      'Bismillaahi walajnaa, wa bismillaahi kharajnaa, wa \'alallaahi Rabbinaa tawakkalnaa. Thumma yusallim \'alaa ahlih.',
  'leave_home_1':
      'Bismillaah, tawakkaltu \'alallaah, wa laa hawla wa laa quwwata illaa billaah.',
  'new_clothes_1':
      'Allaahumma lakal-hamdu anta kasawtaneeh, as\'aluka min khayrihi wa khayri maa suni\'a lah, wa a\'oodhu bika min sharrihi wa sharri maa suni\'a lah.',
  'enter_restroom_1':
      'Bismillaah, Allaahumma innee a\'oodhu bika minal-khubthi wal-khabaa\'ith.',
  'leave_restroom_1':
      'Ghufraanak.',
  'quran_completion_1':
      'Allaahummarhamnee bil-Qur\'aan, waj\'alhu lee imaaman wa nooran wa hudan wa rahmah. Allaahumma dhakkirnee minhu maa naseet, wa \'allimnee minhu maa jahilt, warzuqnee tilaawatahu aanaa\'al-layli wa atraafan-nahaar, waj\'alhu lee hujjatan yaa Rabbal-\'aalameen.',
};

/// المعنى الإنجليزي لكل ذكر.
const Map<String, String> kEnZikrMeaning = {
  'morning_1':
      'Allah! There is no god but Him, the Ever-Living, the Self-Sustaining. Neither drowsiness nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is there that can intercede with Him except by His permission? He knows what is before them and what is behind them, and they encompass nothing of His knowledge except what He wills. His Throne extends over the heavens and the earth, and preserving them does not weary Him. He is the Most High, the Most Great. (Ayat al-Kursi)',
  'morning_2':
      'In the name of Allah, the Most Gracious, the Most Merciful. Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, and there is none comparable to Him. (Surat Al-Ikhlas)',
  'morning_3':
      'In the name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of daybreak, from the evil of what He has created, from the evil of darkness when it settles, from the evil of those who blow on knots, and from the evil of an envier when he envies. (Surat Al-Falaq)',
  'morning_4':
      'In the name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of mankind, the King of mankind, the God of mankind, from the evil of the whispering retreating devil, who whispers in the hearts of mankind, from among jinn and mankind. (Surat An-Nas)',
  'morning_5':
      'We have entered the morning and the dominion belongs to Allah, and all praise is for Allah. There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. My Lord, I ask You for the good of this day and the good of what follows it, and I seek refuge in You from the evil of this day and the evil of what follows it. My Lord, I seek refuge in You from laziness and the misery of old age. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.',
  'morning_6':
      'O Allah, You are my Lord; there is no god but You. You created me and I am Your servant, and I keep Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for none forgives sins except You. (Sayyid al-Istighfar)',
  'morning_7':
      'I am pleased with Allah as my Lord, with Islam as my religion, and with Muhammad, peace be upon him, as my Prophet.',
  'morning_8':
      'O Allah, this morning I call You to witness, and I call to witness the bearers of Your Throne, Your angels and all of Your creation, that You are Allah, there is no god but You alone, with no partner, and that Muhammad is Your servant and Messenger.',
  'morning_9':
      'O Allah, whatever blessing has come to me or to any of Your creation this morning is from You alone, with no partner. So to You is all praise and to You is all thanks.',
  'morning_10':
      'Allah is sufficient for me. There is no god but Him. In Him I place my trust, and He is the Lord of the Mighty Throne.',
  'morning_11':
      'In the name of Allah, with whose name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.',
  'morning_12':
      'O Allah, by You we enter the morning, by You we enter the evening, by You we live and by You we die, and to You is the resurrection.',
  'morning_13':
      'We have entered the morning upon the natural religion of Islam, the word of sincerity, the religion of our Prophet Muhammad, peace be upon him, and the creed of our father Abraham, upright and submitting to Allah, and he was not of the polytheists.',
  'morning_14':
      'Glory be to Allah and praise be to Him, as many times as the number of His creation, as much as pleases Him, as much as the weight of His Throne, and as much as the ink of His words.',
  'morning_15':
      'O Allah, grant me health in my body. O Allah, grant me health in my hearing. O Allah, grant me health in my sight. There is no god but You.',
  'morning_16':
      'O Allah, I seek refuge in You from disbelief and poverty, and I seek refuge in You from the punishment of the grave. There is no god but You.',
  'morning_17':
      'O Allah, I ask You for pardon and well-being in this world and the next. O Allah, I ask You for pardon and well-being in my religion, my worldly affairs, my family and my wealth. O Allah, conceal my faults and calm my fears. O Allah, protect me from before me and behind me, from my right and my left, and from above me, and I seek refuge in Your greatness from being swallowed up from beneath me.',
  'morning_18':
      'O Ever-Living, O Self-Sustaining, in Your mercy I seek relief. Set right all my affairs, and do not leave me to myself even for the blink of an eye.',
  'morning_19':
      'We have entered the morning and the dominion belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of this day: its opening, its victory, its light, its blessing and its guidance, and I seek refuge in You from the evil within it and the evil that follows it.',
  'morning_20':
      'O Allah, Knower of the unseen and the seen, Creator of the heavens and the earth, Lord and Sovereign of all things. I bear witness that there is no god but You. I seek refuge in You from the evil of my own soul, from the evil of Satan and his call to partner others with Allah, and from doing wrong to myself or bringing it upon another Muslim.',
  'morning_21':
      'I seek refuge in the perfect words of Allah from the evil of what He has created.',
  'morning_22':
      'O Allah, send prayers, peace and blessings upon our Prophet Muhammad.',
  'morning_23':
      'O Allah, we seek refuge in You from knowingly associating anything with You, and we ask Your forgiveness for what we do not know.',
  'morning_24':
      'O Allah, I seek refuge in You from worry and grief, from helplessness and laziness, from cowardice and miserliness, and from being overwhelmed by debt and overpowered by men.',
  'morning_25':
      'I seek forgiveness from Allah the Mighty, besides whom there is no god, the Ever-Living, the Self-Sustaining, and I repent to Him.',
  'morning_26':
      'My Lord, all praise is Yours, as befits the majesty of Your face and the greatness of Your authority.',
  'morning_27':
      'O Allah, I ask You for beneficial knowledge, good provision, and accepted deeds.',
  'morning_28':
      'O Allah, You are my Lord; there is no god but You. In You I place my trust, and You are the Lord of the Mighty Throne. What Allah wills happens, and what He does not will does not happen. There is no power and no strength except with Allah, the Most High, the Most Great. I know that Allah has power over all things and that Allah encompasses all things in knowledge. O Allah, I seek refuge in You from the evil of myself and from the evil of every creature You hold by its forelock. Indeed my Lord is on a straight path.',
  'morning_29':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things.',
  'morning_30':
      'Glory be to Allah and praise be to Him.',
  'morning_31':
      'I seek Allah\'s forgiveness and I repent to Him.',
  'evening_1':
      'In the name of Allah, with whose name nothing on earth or in heaven can cause harm, and He is the All-Hearing, the All-Knowing.',
  'evening_2':
      'I am pleased with Allah as my Lord, with Islam as my religion, and with Muhammad, peace be upon him, as my Prophet.',
  'evening_3':
      'O Allah, by You we enter the evening, by You we enter the morning, by You we live and by You we die, and to You is the final return.',
  'evening_4':
      'Glory be to Allah and praise be to Him.',
  'evening_5':
      'Glory be to Allah and praise be to Him, as many times as the number of His creation, as much as pleases Him, as much as the weight of His Throne, and as much as the ink of His words.',
  'evening_6':
      'O Allah, this evening I call You to witness, and I call to witness the bearers of Your Throne, Your angels and all of Your creation, that You are Allah, there is no god but You, and that Muhammad is Your servant and Messenger.',
  'evening_7':
      'O Allah, send prayers, peace and blessings upon our Prophet Muhammad.',
  'evening_8':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things.',
  'evening_9':
      'We have entered the evening upon the natural religion of Islam, the word of sincerity, the religion of our Prophet Muhammad, peace be upon him, and the creed of our father Abraham, upright and submitting to Allah, and he was not of the polytheists.',
  'evening_10':
      'O Allah, whatever blessing has come to me or to any of Your creation this evening is from You alone, with no partner. So to You is all praise and to You is all thanks.',
  'evening_11':
      'O Allah, grant me health in my body, my hearing and my sight. There is no god but You. O Allah, I seek refuge in You from disbelief and poverty. O Allah, I seek refuge in You from the punishment of the grave. There is no god but You.',
  'evening_12':
      'O Allah, we seek refuge in You from knowingly associating anything with You, and we ask Your forgiveness for what we do not know.',
  'evening_13':
      'I seek forgiveness from Allah the Mighty, besides whom there is no god, the Ever-Living, the Self-Sustaining, and I repent to Him.',
  'evening_15':
      'O Ever-Living, O Self-Sustaining, in Your mercy I seek relief. Set right all my affairs, and do not leave me to myself even for the blink of an eye.',
  'evening_16':
      'O Allah, Knower of the unseen and the seen, Creator of the heavens and the earth, Lord and Sovereign of all things. I bear witness that there is no god but You. I seek refuge in You from the evil of my soul and from the evil of Satan and his call to partner others with Allah.',
  'evening_17':
      'O Allah, Creator of the heavens and the earth, Knower of the unseen and the seen, there is no god but You, Lord and Sovereign of all things. I seek refuge in You from the evil of my soul, from the evil of Satan and his call to partner others with Allah, and from doing wrong to myself or bringing it upon another Muslim.',
  'evening_18':
      'O Allah, I seek refuge in You from worry and grief, helplessness and laziness, miserliness and cowardice, the burden of debt and being overpowered by men.',
  'evening_19':
      'I seek refuge in the perfect words of Allah from the evil of what He has created.',
  'evening_20':
      'O Allah, I ask You for pardon and well-being in this world and the next. O Allah, I ask You for pardon and well-being in my religion, my worldly affairs, my family and my wealth. O Allah, conceal my faults and calm my fears. Protect me from before me and behind me, from my right and my left, and from above me, and I seek refuge in Your greatness from being swallowed up from beneath me.',
  'evening_21':
      'We have entered the evening and the dominion belongs to Allah, and all praise is for Allah. There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. My Lord, I ask You for the good of this night and the good of what follows it, and I seek refuge in You from the evil of this night and the evil of what follows it. My Lord, I seek refuge in You from laziness and the misery of old age. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.',
  'evening_22':
      'O Allah, You are my Lord; there is no god but You. You created me and I am Your servant, and I keep Your covenant and promise as best I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me and I acknowledge my sin, so forgive me, for none forgives sins except You.',
  'evening_23':
      'O Allah, I ask You for the good of this night: its opening, its victory, its light, its blessing and its guidance, and I seek refuge in You from the evil within it and the evil that follows it.',
  'evening_24':
      'The Messenger believes in what was revealed to him from his Lord, and so do the believers. All believe in Allah, His angels, His books and His messengers. We make no distinction between any of His messengers. They say: We hear and we obey. Your forgiveness, our Lord, and to You is the final return. Allah does not burden a soul beyond its capacity. It has what it has earned and it bears what it has earned. Our Lord, do not hold us accountable if we forget or make a mistake. Our Lord, do not place upon us a burden like the one You placed on those before us. Our Lord, do not burden us with more than we have the strength to bear. Pardon us, forgive us and have mercy on us. You are our Protector, so help us against the disbelieving people. (Al-Baqarah 2:285-286)',
  'evening_25':
      'Allah! There is no god but Him, the Ever-Living, the Self-Sustaining. Neither drowsiness nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is there that can intercede with Him except by His permission? He knows what is before them and what is behind them, and they encompass nothing of His knowledge except what He wills. His Throne extends over the heavens and the earth, and preserving them does not weary Him. He is the Most High, the Most Great. (Ayat al-Kursi)',
  'evening_26':
      'Recite the three surahs in full: Al-Ikhlas, then Al-Falaq, then An-Nas, and repeat the set three times.',
  'evening_27':
      'O Allah, I ask You for all good, in this life and the next, what I know of it and what I do not know. I seek refuge in You from all evil, in this life and the next, what I know of it and what I do not know. O Allah, I ask You for the good that Your servant and Prophet asked You for, and I seek refuge in You from the evil that Your servant and Prophet sought refuge from. I ask You for Paradise and for the words and deeds that bring one closer to it, and I seek refuge in You from the Fire and from the words and deeds that bring one closer to it. And I ask You to make every decree You have ordained for me good.',
  'evening_28':
      'O Allah, I am Your servant, the son of Your servant, the son of Your maidservant. My forelock is in Your hand, Your judgment over me is certain, and Your decree concerning me is just. I ask You by every name that is Yours, by which You have named Yourself, or revealed in Your Book, or taught to any of Your creation, or kept to Yourself in the knowledge of the unseen with You: make the Quran the spring of my heart, the light of my chest, the departure of my sorrow and the relief of my worry.',
  'evening_29':
      'O Allah, I ask You for the good that Your Prophet Muhammad, peace be upon him, asked You for, and I seek refuge in You from the evil that Your Prophet Muhammad, peace be upon him, sought refuge from. You are the One whose help is sought, the message is Yours to deliver, and there is no power and no strength except with Allah.',
  'evening_30':
      'My Lord, this evening we ask You for all mercy and forgiveness. Make our children and our intentions righteous, unite our hearts, conceal our faults, relieve our worries, heal our sick, have mercy on our dead, strengthen our religion, widen our provision, and lengthen our lives in health, well-being, obedience and good deeds. And make the graves of our dead a garden from the gardens of Paradise.',
  'evening_31':
      'O Allah, You are my Lord; there is no god but You. In You I place my trust, and You are the Lord of the Mighty Throne. What Allah wills happens, and what He does not will does not happen. There is no power and no strength except with Allah, the Most High, the Most Great. I know that Allah has power over all things and that Allah encompasses all things in knowledge. O Allah, I seek refuge in You from the evil of myself and from the evil of every creature You hold by its forelock. Indeed my Lord is on a straight path.',
  'evening_32':
      'O Allah, Lord of the seven heavens and all they cover, Lord of the earths and all they carry, Lord of the devils and all they lead astray: be my protector against all of Your creation, so that none of them may wrong me or transgress against me. Mighty is Your protection, majestic is Your praise, there is no god but You, and there is no god except You.',
  'evening_33':
      'I seek refuge in the perfect words of Allah from His anger and punishment, from the evil of His servants, from the whisperings of the devils, and from their presence near me.',
  'evening_34':
      'Recite Surat Ad-Dukhan in full from the Quran.',
  'evening_35':
      'Recite Surat Al-Waqi\'ah in full from the Quran.',
  'sleep_1':
      'O Allah, in Your name I die and I live.',
  'sleep_2':
      'O Allah, You created my soul and You take it back. To You belong its death and its life. If You take it, forgive it, and if You give it life, protect it. O Allah, I ask You for well-being.',
  'sleep_3':
      'O Allah, Lord of the heavens, Lord of the earth and Lord of the Mighty Throne, our Lord and the Lord of all things, Splitter of the seed and the date-stone, Revealer of the Torah, the Gospel and the Furqan. I seek refuge in You from the evil of everything You hold by its forelock. You are the First, and nothing is before You. You are the Last, and nothing is after You. You are the Manifest, and nothing is above You. You are the Hidden, and nothing is beneath You. Settle our debts and enrich us from poverty.',
  'sleep_4':
      'O Allah, I seek refuge in Your noble face and Your perfect words from the evil of everything You hold by its forelock. O Allah, You remove debt and sin. O Allah, Your army is never defeated, Your promise is never broken, and the might of the mighty cannot benefit them against You. Glory and praise be to You.',
  'sleep_5':
      'In Your name, my Lord, I lay down my side, and by You I raise it. If You take my soul, have mercy on it, and if You release it, protect it as You protect Your righteous servants.',
  'sleep_6':
      'Praise be to Allah who fed us and gave us drink, who sufficed us and sheltered us, for how many have no one to suffice them or shelter them.',
  'sleep_7':
      'O Allah, protect me from Your punishment on the day You resurrect Your servants.',
  'sleep_8':
      'Glory be to Allah (33 times). Praise be to Allah (33 times). Allah is the Greatest (34 times).',
  'sleep_9':
      'O Allah, I submit myself to You, turn my face to You, entrust my back to You and commit my affair to You, out of hope and fear of You. There is no refuge and no escape from You except to You. I believe in Your Book which You revealed and in Your Prophet whom You sent.',
  'sleep_10':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. Praise be to Allah, glory be to Allah, there is no god but Allah, Allah is the Greatest, and there is no power and no strength except with Allah.',
  'sleep_11':
      'Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, and there is none comparable to Him. (Surat Al-Ikhlas)',
  'sleep_12':
      'Say: I seek refuge in the Lord of daybreak, from the evil of what He has created, from the evil of darkness when it settles, from the evil of those who blow on knots, and from the evil of an envier when he envies. (Surat Al-Falaq)',
  'sleep_13':
      'Say: I seek refuge in the Lord of mankind, the King of mankind, the God of mankind, from the evil of the whispering retreating devil, who whispers in the hearts of mankind, from among jinn and mankind. (Surat An-Nas)',
  'sleep_14':
      'Say: O disbelievers, I do not worship what you worship, nor do you worship what I worship. I will never worship what you worship, nor will you ever worship what I worship. You have your religion, and I have mine. (Surat Al-Kafirun)',
  'sleep_15':
      'Allah! There is no god but Him, the Ever-Living, the Self-Sustaining. Neither drowsiness nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is there that can intercede with Him except by His permission? He knows what is before them and what is behind them, and they encompass nothing of His knowledge except what He wills. His Throne extends over the heavens and the earth, and preserving them does not weary Him. He is the Most High, the Most Great. (Ayat al-Kursi)',
  'sleep_16':
      'The Messenger believes in what was revealed to him from his Lord, and so do the believers. All believe in Allah, His angels, His books and His messengers. We make no distinction between any of His messengers. They say: We hear and we obey. Your forgiveness, our Lord, and to You is the final return. Allah does not burden a soul beyond its capacity. It has what it has earned and it bears what it has earned. Our Lord, do not hold us accountable if we forget or make a mistake. Our Lord, do not place upon us a burden like the one You placed on those before us. Our Lord, do not burden us with more than we have the strength to bear. Pardon us, forgive us and have mercy on us. You are our Protector, so help us against the disbelieving people. (Al-Baqarah 2:285-286)',
  'sleep_17':
      'There is no god but Allah, the One, the Irresistible, Lord of the heavens and the earth and all that is between them, the Almighty, the Ever-Forgiving.',
  'sleep_18':
      'Praise be to Allah who gave us life after causing us to die, and to Him is the resurrection.',
  'sleep_19':
      'O Allah, there is no god but You; glory be to You. O Allah, I ask Your forgiveness for my sin and I ask for Your mercy. O Allah, increase me in knowledge, do not let my heart deviate after You have guided me, and grant me mercy from Yourself. You are indeed the Bestower.',
  'sleep_20':
      'I seek refuge in the perfect words of Allah from His anger and punishment, from the evil of His servants, from the whisperings of the devils, and from their presence near me.',
  'sleep_21':
      'O Allah, Lord of the seven heavens and all they cover, Lord of the earths and all they carry, Lord of the devils and all they lead astray: be my protector against the evil of all Your creation, so that none of them may wrong me or transgress. Mighty is Your protection and blessed is Your name.',
  'prayer_1':
      'I seek Allah\'s forgiveness.',
  'prayer_2':
      'O Allah, You are Peace and from You comes peace. Blessed are You, O Possessor of majesty and honor.',
  'prayer_3':
      'O Allah, none can withhold what You give, none can give what You withhold, and the might of the mighty cannot benefit them against You.',
  'prayer_4':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. There is no power and no strength except with Allah. There is no god but Allah and we worship none but Him. His are the blessings, His is the grace and His is the finest praise. There is no god but Allah; we are sincere to Him in religion, even if the disbelievers dislike it.',
  'prayer_5':
      'Glory be to Allah.',
  'prayer_6':
      'Praise be to Allah.',
  'prayer_7':
      'Allah is the Greatest.',
  'prayer_8':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things.',
  'prayer_9':
      'Recite Ayat al-Kursi (Al-Baqarah: 255).',
  'prayer_10':
      'Recite Surat Al-Ikhlas.',
  'prayer_11':
      'Recite Surat Al-Falaq.',
  'prayer_12':
      'Recite Surat An-Nas.',
  'prayer_13':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise. He gives life and causes death, and He has power over all things.',
  'ramadan_1':
      'Our Lord, grant us good in this world and good in the Hereafter, and protect us from the punishment of the Fire.',
  'ramadan_2':
      'My Lord, expand my chest for me and make my task easy for me.',
  'ramadan_3':
      'O Allah, help me to remember You, to thank You, and to worship You in the best manner.',
  'ramadan_4':
      'O Allah, accept my fasting and my night prayer, and forgive my sin.',
  'wake_1':
      'Praise be to Allah who gave us life after causing us to die, and to Him is the resurrection.',
  'wake_2':
      'There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. Glory be to Allah, praise be to Allah, there is no god but Allah, Allah is the Greatest, and there is no power and no strength except with Allah. Then he said: O Allah, forgive me.',
  'opening_1':
      'Glory and praise be to You, O Allah. Blessed is Your name, exalted is Your majesty, and there is no god but You.',
  'opening_2':
      'O Allah, put distance between me and my sins as You have put distance between the east and the west. O Allah, cleanse me of my sins as a white garment is cleansed of dirt.',
  'tashahhud_1':
      'All greetings, prayers and good words are for Allah. Peace be upon you, O Prophet, and the mercy of Allah and His blessings. Peace be upon us and upon the righteous servants of Allah. I bear witness that there is no god but Allah, and I bear witness that Muhammad is His servant and Messenger.',
  'tashahhud_2':
      'O Allah, send prayers upon Muhammad and the family of Muhammad, as You sent prayers upon Abraham and the family of Abraham. You are Praiseworthy and Glorious. And bless Muhammad and the family of Muhammad, as You blessed Abraham and the family of Abraham. You are Praiseworthy and Glorious.',
  'ruku_1':
      'Glory be to my Lord, the Most Great.',
  'ruku_2':
      'Glory and praise be to You, O Allah, our Lord. O Allah, forgive me.',
  'sujood_1':
      'Glory be to my Lord, the Most High.',
  'sujood_2':
      'Glory and praise be to You, O Allah, our Lord. O Allah, forgive me.',
  'between_sujood_1':
      'My Lord, forgive me. My Lord, forgive me.',
  'between_sujood_2':
      'O Allah, forgive me, have mercy on me, guide me, mend my affairs, grant me well-being and provide for me.',
  'athan_1':
      'He repeats what the muezzin says, then sends blessings upon the Prophet ﷺ.',
  'athan_2':
      'O Allah, Lord of this perfect call and the prayer about to be established, grant Muhammad the intercession and the favor, and raise him to the praiseworthy station that You have promised him.',
  'enter_mosque_1':
      'In the name of Allah, and peace and blessings be upon the Messenger of Allah. O Allah, open for me the doors of Your mercy.',
  'leave_mosque_1':
      'In the name of Allah, and peace and blessings be upon the Messenger of Allah. O Allah, I ask You for Your bounty.',
  'before_wudu_1':
      'In the name of Allah.',
  'after_wudu_1':
      'I bear witness that there is no god but Allah alone, with no partner, and I bear witness that Muhammad is His servant and Messenger.',
  'after_wudu_2':
      'O Allah, make me among those who repent and make me among those who purify themselves.',
  'food_1':
      'In the name of Allah.',
  'food_2':
      'Praise be to Allah who fed me this and provided it for me, without any power or strength from myself.',
  'istikharah_1':
      'O Allah, I seek Your guidance through Your knowledge, I seek Your ability through Your power, and I ask You from Your immense bounty. You are able and I am not, You know and I do not, and You are the Knower of the unseen.',
  'enter_home_1':
      'In the name of Allah we enter, in the name of Allah we leave, and upon Allah our Lord we rely. Then he greets his family with salaam.',
  'leave_home_1':
      'In the name of Allah. I place my trust in Allah, and there is no power and no strength except with Allah.',
  'new_clothes_1':
      'O Allah, to You is the praise; You have clothed me with it. I ask You for its good and the good for which it was made, and I seek refuge in You from its evil and the evil for which it was made.',
  'enter_restroom_1':
      'In the name of Allah. O Allah, I seek refuge in You from male and female evil spirits.',
  'leave_restroom_1':
      'I seek Your forgiveness.',
  'quran_completion_1':
      'O Allah, have mercy on me through the Quran, and make it for me a guide, a light, a guidance and a mercy. O Allah, remind me of what I have forgotten of it, teach me what I do not know of it, and grant me its recitation during the hours of the night and the ends of the day. And make it a proof in my favor, O Lord of the worlds.',
};

/// نصوص واجهة شاشة الأذكار (الأقسام، المصادر، الملاحظات).
const Map<String, String> kEnAdhkarUi = {
  'أذكار الصباح':
      'Morning Adhkar',
  'أذكار المساء':
      'Evening Adhkar',
  'أذكار النوم':
      'Sleep Adhkar',
  'أذكار بعد الصلاة':
      'Adhkar After Prayer',
  'أدعية رمضان':
      'Ramadan Duas',
  'أذكار الاستيقاظ':
      'Waking Up Adhkar',
  'دعاء الاستفتاح':
      'Opening Supplication',
  'أذكار التشهد':
      'Tashahhud Adhkar',
  'أدعية الركوع':
      'Duas in Ruku',
  'أدعية السجود':
      'Duas in Sujood',
  'بين السجدتين':
      'Between the Two Prostrations',
  'أذكار سماع الأذان':
      'Adhkar When Hearing the Adhan',
  'دخول المسجد':
      'Entering the Mosque',
  'الخروج من المسجد':
      'Leaving the Mosque',
  'قبل الوضوء':
      'Before Wudu',
  'بعد الوضوء':
      'After Wudu',
  'الطعام والشراب':
      'Food and Drink',
  'دعاء الاستخارة':
      'Istikharah Supplication',
  'دخول المنزل':
      'Entering the Home',
  'الخروج من المنزل':
      'Leaving the Home',
  'لبس الثوب الجديد':
      'Wearing New Clothes',
  'اللبس والخلع':
      'Dressing and Undressing',
  'دخول الخلاء':
      'Entering the Restroom',
  'الخروج من الخلاء':
      'Leaving the Restroom',
  'دعاء ختم القرآن':
      'Dua for Completing the Quran',
  'مرة واحدة':
      'Once',
  '3 مرات':
      '3 times',
  '4 مرات':
      '4 times',
  '7 مرات':
      '7 times',
  '10 مرات':
      '10 times',
  '100 مرة':
      '100 times',
  'لم يحدد المقال عددًا':
      'No specific count mentioned',
  'صباحًا ومساءً وعند النوم':
      'Morning, evening and at bedtime',
  '3 مرات لكل سورة':
      '3 times for each surah',
  'دعاء عام بلا عدد محدد':
      'General supplication, no set count',
  'قراءة السورة بلا عدد محدد':
      'Recite the surah, no set count',
  '33، 33، 34 مرة':
      '33, 33 and 34 times',
  'عند الأرق':
      'When unable to sleep',
  'عند الفزع':
      'When startled from sleep',
  'عند التقلب':
      'When turning over in bed',
  'عند الاستيقاظ':
      'Upon waking',
  'متفق عليه من حديث ابن مسعود رضي الله عنه':
      'Agreed upon (Bukhari and Muslim), narrated by Ibn Mas\'ud, may Allah be pleased with him',
  'رواه أبو داود وابن ماجه وأحمد وحسنه الألباني':
      'Narrated by Abu Dawud, Ibn Majah and Ahmad; graded hasan by Al-Albani',
  'رواه البخاري ومسلم من حديث حذيفة رضي الله عنه':
      'Narrated by Bukhari and Muslim from Hudhayfah, may Allah be pleased with him',
  'رواه النسائي وصححه الألباني (دبر كل صلاة مكتوبة)':
      'Narrated by An-Nasa\'i; graded sahih by Al-Albani (after every obligatory prayer)',
  'متفق عليه من حديث المغيرة بن شعبة رضي الله عنه':
      'Agreed upon (Bukhari and Muslim), narrated by Al-Mughirah ibn Shu\'bah, may Allah be pleased with him',
  'رواه أبو داود والترمذي وابن ماجه وحسنه الألباني':
      'Narrated by Abu Dawud, At-Tirmidhi and Ibn Majah; graded hasan by Al-Albani',
  'رواه أبو داود وحسنه الألباني':
      'Narrated by Abu Dawud; graded hasan by Al-Albani',
  'سورة البقرة: ٢٠١ — من أدعية القرآن الجامعة':
      'Surat Al-Baqarah: 201, one of the comprehensive duas of the Quran',
  'رواه أبو داود والترمذي وابن ماجه وصححه الألباني':
      'Narrated by Abu Dawud, At-Tirmidhi and Ibn Majah; graded sahih by Al-Albani',
  'رواه البخاري من حديث عبادة بن الصامت رضي الله عنه':
      'Narrated by Bukhari from \'Ubadah ibn As-Samit, may Allah be pleased with him',
  'متفق عليه من حديث عائشة رضي الله عنها':
      'Agreed upon (Bukhari and Muslim), narrated by \'A\'ishah, may Allah be pleased with her',
  'رواه أبو داود والنسائي وصححه الألباني':
      'Narrated by Abu Dawud and An-Nasa\'i; graded sahih by Al-Albani',
  'رواه أبو داود والترمذي والنسائي وصححه الألباني':
      'Narrated by Abu Dawud, At-Tirmidhi and An-Nasa\'i; graded sahih by Al-Albani',
  'رواه أحمد والترمذي وحسنه (عشر مرات بعد الفجر والمغرب)':
      'Narrated by Ahmad and At-Tirmidhi, who graded it hasan (ten times after Fajr and Maghrib)',
  'رواه مسلم وأبو داود وصححه الألباني':
      'Narrated by Muslim and Abu Dawud; graded sahih by Al-Albani',
  'دعاء عام عند ختم القرآن، وليس نصاً صحيحاً عن النبي ﷺ':
      'A general dua at the completion of the Quran, not an authentic text from the Prophet ﷺ',
  'رواه مسلم (ترديد الأذان والصلاة على النبي ﷺ)':
      'Narrated by Muslim (repeating the adhan and sending blessings on the Prophet ﷺ)',
  'رواه الترمذي وصححه الألباني':
      'Narrated by At-Tirmidhi; graded sahih by Al-Albani',
  'رواه مسلم (ثلاثاً وثلاثين)':
      'Narrated by Muslim (thirty-three times)',
  'سورة طه: ٢٥–٢٦ — دعاء موسى عليه السلام':
      'Surat Taha: 25-26, the dua of Musa (Moses), peace be upon him',
  'رواه البخاري من حديث جابر رضي الله عنه':
      'Narrated by Bukhari from Jabir, may Allah be pleased with him',
  'رواه البخاري ومسلم (فإذا نسي فليقل: بسم الله في أوله وآخره)':
      'Narrated by Bukhari and Muslim (if he forgets, let him say: In the name of Allah at its beginning and its end)',
  'متفق عليه من حديث أبي هريرة رضي الله عنه':
      'Agreed upon (Bukhari and Muslim), narrated by Abu Hurayrah, may Allah be pleased with him',
  'رواه مسلم (تمام المائة بعد التسبيح والتحميد والتكبير)':
      'Narrated by Muslim (completing the hundred after the tasbih, tahmid and takbir)',
  'رواه أبو داود والترمذي والنسائي وأحمد':
      'Narrated by Abu Dawud, At-Tirmidhi, An-Nasa\'i and Ahmad',
  'رواه أبو داود وابن ماجه وصححه الألباني':
      'Narrated by Abu Dawud and Ibn Majah; graded sahih by Al-Albani',
  'رواه مسلم من حديث ثوبان رضي الله عنه':
      'Narrated by Muslim from Thawban, may Allah be pleased with him',
  'رواه أبو داود والنسائي وصححه الألباني (دبر كل صلاة)':
      'Narrated by Abu Dawud and An-Nasa\'i; graded sahih by Al-Albani (after every prayer)',
  'رواه أبو داود والترمذي وصححه الألباني':
      'Narrated by Abu Dawud and At-Tirmidhi; graded sahih by Al-Albani',
  'رواه مسلم من حديث عبد الله بن الزبير رضي الله عنهما':
      'Narrated by Muslim from \'Abdullah ibn Az-Zubayr, may Allah be pleased with them both',
  'رواه مسلم من حديث عمر بن الخطاب رضي الله عنه':
      'Narrated by Muslim from \'Umar ibn Al-Khattab, may Allah be pleased with him',
  'متفق عليه (الصلاة الإبراهيمية في التشهد الأخير)':
      'Agreed upon (Bukhari and Muslim): the Ibrahimic salawat in the final tashahhud',
  'متفق عليه وزيادة التسمية رواها سعيد بن منصور وصححها الألباني':
      'Agreed upon (Bukhari and Muslim); the addition of the basmalah was narrated by Sa\'id ibn Mansur and graded sahih by Al-Albani',
  'رواه مسلم':
      'Narrated by Muslim',
  'دعاء عام، وليس نصاً صحيحاً عن النبي ﷺ':
      'A general dua, not an authentic text from the Prophet ﷺ',
  'وصية: لا تجعل هذه الأذكار مجرد كلمات ترددها بسرعة، بل استحضر أنك تودع يومك وتستودع نفسك لله سبحانه وتعالى.\n\nاللهم باسمك نموت ونحيا، اللهم احفظنا بحفظك، واغفر لنا ذنوبنا، وارحمنا برحمتك، واجعل آخر كلامنا من الدنيا شهادة أن لا إله إلا الله وأن محمدًا رسول الله.':
      'A reminder: do not let these adhkar be mere words you recite quickly. Be mindful that you are bidding your day farewell and entrusting yourself to Allah, glory be to Him.\n\nO Allah, in Your name we die and we live. O Allah, protect us with Your protection, forgive us our sins, have mercy on us with Your mercy, and make the last words we speak in this world the testimony that there is no god but Allah and that Muhammad is the Messenger of Allah.',
  'أذكار مرتبطة بأوقات اليوم:\n• بعد الفجر: أذكار الصباح\n• قبل الإفطار: الدعاء بما تحب\n• عند الإفطار: ذهب الظمأ وابتلت العروق وثبت الأجر إن شاء الله (رواه أبو داود وحسنه الألباني)\n• بعد المغرب: أذكار المساء\n• قبل النوم: أذكار النوم':
      'Adhkar linked to the times of the day:\n• After Fajr: the morning adhkar\n• Before breaking the fast: make any dua you like\n• When breaking the fast: Dhahaba az-zama\' wabtallatil-\'urooq wa thabatal-ajru in shaa\' Allah (The thirst is gone, the veins are moistened and the reward is confirmed, if Allah wills) (narrated by Abu Dawud; graded hasan by Al-Albani)\n• After Maghrib: the evening adhkar\n• Before sleep: the sleep adhkar',
  'تم حفظ الذكر في الإشارات المرجعية':
      'Dhikr saved to bookmarks',
  'تمت إزالة الإشارة المرجعية':
      'Bookmark removed',
  'تمت إعادة ضبط عدادات القسم الحالي':
      'Counters for this section have been reset',
  'إحصائيات وخيارات القسم':
      'Section statistics and options',
  'إعادة ضبط جميع عدادات القسم':
      'Reset all counters in this section',
  'إعادة دورة القسم':
      'Restart this section',
  'الأذكار والأدعية':
      'Adhkar & Duas',
  'إحصائيات القسم وخياراته':
      'Section statistics and options',
  'إعادة الدورة':
      'Restart',
  'إيقاف الصوت': 'Stop audio',
  'استماع للذكر': 'Listen to dhikr',
  'تعذّر نطق الذكر؛ تأكد من تثبيت محرك نطق عربي في الجهاز':
      'Could not speak the dhikr; make sure an Arabic text-to-speech engine is installed',
  'تم نسخ الذكر':
      'Dhikr copied',
  'حفظ كإشارة مرجعية (ضغط مطول للنسخ)':
      'Bookmark (long-press to copy)',
};

String? zikrTranslitOf(String id) => AppLang.isEn ? kEnZikrTranslit[id] : null;

String? zikrMeaningOf(String id) => AppLang.isEn ? kEnZikrMeaning[id] : null;

/// يترجم نصاً من شاشة الأذكار عند اختيار الإنجليزية.
String adhkarTr(String ar) {
  if (!AppLang.isEn) return ar;
  return kEnAdhkarUi[ar] ?? tr(ar);
}
