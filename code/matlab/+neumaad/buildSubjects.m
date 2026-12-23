function Subjects = buildSubjects(P)
%NEUMAAD.BUILDSUBJECTS  Per-participant structures with composite scores only.
%   Subjects = neumaad.buildSubjects(neumaad.computeProcessed(rawXlsx))
%   Layout (v3; identical to the Python neumaad.questionnaire.build_subjects):
%     Sxx.SubjectID, Sxx.AdVersion
%     Sxx.Demographics: Age, Gender, DominantHand, Education, MaritalStatus, Children
%     Sxx.Profile.ShoppingBehavior: SupermarketVisitsPerWeek, SupermarketVisitDuration, UsesShoppingList
%     Sxx.Profile.ChoiceInfluence: Price, Brand, Discount, Promotion, Recommendations (1-10)
%     Sxx.Profile: ImpulsiveBuying, VarietySeeking, UtilitarianShopping, HedonicShopping, DealSeeking
%     Sxx.Stimuli.Video.Advertisement.AttitudeScore, Sxx.Stimuli.Video.Cartoon.AttitudeScore
%     Sxx.Stimuli.Products.RecallCount
%     Sxx.Stimuli.Products.ProductN.GroundTruth: product_name, price, on_offer, offer_type
%     Sxx.Stimuli.Products.ProductN.ParticipantResponse: recalled, on_offer, recalled_price,
%         price_not_remembered, attitude_score, familiarity, purchase_intention_score,
%         purchase_factors
%   Product1 Dettol, Product2 Fairy, Product3 Nestle Fitness, Product4 Sithon Honey.
%   Missing numbers are NaN, missing text is '' (e.g. products that were not recalled).
%   Text fields are char vectors.
%   Item-level answers are not stored (see the questionnaire workbooks).
cfg = neumaad.loadScoring();
Subjects = struct();
for r = 1:height(P)
    sid = txt(P.Subject_ID(r));
    if isempty(sid), continue; end
    S = struct();
    S.SubjectID = sid;
    S.AdVersion = txt(P.Ad_Version(r));
    D.Age = num(P.Age(r)); D.Gender = txt(P.Gender(r)); D.DominantHand = txt(P.Handedness(r));
    D.Education = txt(P.Education(r)); D.MaritalStatus = txt(P.Marital_Status(r));
    D.Children = txt(P.Has_Minor_Children(r));
    S.Demographics = D;
    Pr = struct();
    Pr.ShoppingBehavior.SupermarketVisitsPerWeek = txt(P.Supermarket_Visits_Per_Week(r));
    Pr.ShoppingBehavior.SupermarketVisitDuration = txt(P.Supermarket_Visit_Duration(r));
    Pr.ShoppingBehavior.UsesShoppingList = txt(P.Uses_Shopping_List(r));
    for k = ["Price", "Brand", "Discount", "Promotion", "Recommendations"]
        Pr.ChoiceInfluence.(k) = num(P.("Choice_Influence_" + k)(r));
    end
    for s = 1:numel(cfg.scales)
        f = string(cfg.scales(s).struct_field);
        if f ~= "Advertisement" && f ~= "Cartoon"
            Pr.(f) = num(P.(string(cfg.scales(s).output))(r));
        end
    end
    S.Profile = Pr;
    St = struct();
    St.Video.Advertisement.AttitudeScore = num(P.Ad_Attitude_Score(r));
    St.Video.Cartoon.AttitudeScore = num(P.Cartoon_Attitude_Score(r));
    St.Products.RecallCount = num(P.Recall_Count(r));
    for p = 1:numel(cfg.products)
        pre = string(cfg.products(p).prefix);
        G.product_name = txt(P.(pre + "_GroundTruth_Name")(r));
        G.price = num(P.(pre + "_GroundTruth_Price")(r));
        G.on_offer = txt(P.(pre + "_GroundTruth_On_Offer")(r));
        G.offer_type = txt(P.(pre + "_GroundTruth_Offer_Type")(r));
        A.recalled = txt(P.(pre + "_Recalled")(r));
        A.on_offer = txt(P.(pre + "_On_Offer")(r));
        A.recalled_price = num(P.(pre + "_Recalled_Price")(r));
        A.price_not_remembered = txt(P.(pre + "_Price_Not_Remembered")(r));
        A.attitude_score = num(P.(pre + "_Attitude_Score")(r));
        A.familiarity = num(P.(pre + "_Familiarity")(r));
        A.purchase_intention_score = num(P.(pre + "_Purchase_Intention_Score")(r));
        A.purchase_factors = txt(P.(pre + "_Purchase_Factors")(r));
        St.Products.(cfg.products(p).slot) = struct('GroundTruth', G, 'ParticipantResponse', A);
    end
    S.Stimuli = St;
    Subjects.(sid) = S;
end
end

function v = txt(x)
% text values are char row vectors (readable by scipy.io / h5py; MATLAB strings are not)
if isnumeric(x), if isnan(x), v = ''; else, v = char(string(x)); end, return; end
v = string(x); if ismissing(v), v = ""; end; v = char(strtrim(v));
end

function v = num(x)
if isnumeric(x), v = double(x); return; end
v = str2double(string(x));
end
