using application.Data;
using application.Models;
using application.Models.DTOModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace application.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class BookingController : ControllerBase
    {
        public DatabaseController Database { get; set; }
        private readonly IWebHostEnvironment _environment;

        public BookingController(DatabaseController database, IWebHostEnvironment Environment)
        {
            this.Database = database;
            this._environment = Environment;
        }

        [Authorize(Policy = "RequireUserRole")]
        [Route("sendbookinginfouser")]
        [HttpPost]
        public async Task<IActionResult> GetBookingInfoUser(
            [FromBody] UserEmailInfoModel obj)
        {
            try
            {

                var userNumberClaim =
  User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

                //var ExistingUser = await Database.UserInfos
                //    .FirstOrDefaultAsync(x => x.Email == obj.Email);



                // 3. Get all bookings of current user
                var BookingData = await Database.BookingInfos
                    .Where(x => x.UserNumber == currentUserNumber)
                    .OrderByDescending(x => x.CreatedAt)
                    .ToListAsync();

                if (BookingData.Count<=0)
                {
                    return StatusCode(507,"No booking data available for current user");
                }

                

                // 4. Create final DTO list
                var Result = new List<SendBookingInfoUserDTO>();

                // 5. Process every booking
                foreach (var Booking in BookingData)
                {
                    // 6. Find provider using ProviderEmail
                    var Provider = await Database.UserInfos
                        .FirstOrDefaultAsync(
                            x => x.UserNumber == Booking.ProviderNumber
                        );

                    // If provider doesn't exist, skip this booking
                    if (Provider == null)
                    {
                        continue;
                    }

                    var ServiceData = await Database.ServiceInfos.FirstOrDefaultAsync(x=>x.ServiceName.Trim().ToLower()==Booking.ServiceName.Trim().ToLower());

                    if (ServiceData==null)
                    {
                        return StatusCode(508,"No service registered is booked");
                    }

                    // 7. Attach user + provider + booking information
                    var BookingDTO = new SendBookingInfoUserDTO
                    {
                        //  user information
                        UserAddress = user.Address,
                        UserPhoneNumber = user.PhoneNumber,
                        UserWhatsappPhoneNumber = user.WhatsappPhoneNumber,
                        UserNumber = user.UserNumber,
                        UserLatitude = user.Latitude,
                        UserLongitude = user.Longitude,

                        // Provider information
                        ProviderAddress = Provider.Address,
                        ProviderPhoneNumber = Provider.PhoneNumber,
                        ProviderWhatsappPhoneNumber = Provider.WhatsappPhoneNumber,
                        ProviderNumber = Provider.UserNumber,
                        ProviderLatitude = Provider.Latitude,
                        ProviderLongitude = Provider.Longitude,

                        // Booking information
                        BookId = Booking.BookId,
                        StartDate = Booking.StartDate,
                        EndDate = Booking.EndDate,

                        ProviderBookingDescription =
                            Booking.ProviderBookingDescription,

                        UserBookingDescription =
                            Booking.UserBookingDescription,

                        ServiceName = ServiceData.ServiceName,

                        ServiceId = ServiceData.ServiceId,

                        ProviderServiceId=Booking.ServiceId,

                        Distance = Booking.Distance,

                        UserEmail = user.Email,
                        ProviderEmail = Provider.Email,

                        ProviderApprovalStatus =
                            Booking.ProviderApprovalStatus,

                        UserApprovalStatus =
                            Booking.UserApprovalStatus,

                        ProviderTaskCompleteStatus =
                            Booking.ProviderTaskCompleteStatus,

                        UserTaskCompleteStatus =
                            Booking.UserTaskCompleteStatus,

                        AdvancePaymentAmount =
                            Booking.AdvancePaymentAmount,

                        CreatedAt = Booking.CreatedAt,

                        RequiredAdvancePayment=Booking.RequiredAdvancePayment,
                        
                        RatingValueUser=Booking.RatingValueUser,

                        DomesticPrice = ServiceData.DomesticPrice,
                        InternationalPrice = ServiceData.InternationalPrice,
                        DomesticPriceDiscount = ServiceData.DomesticPriceDiscount,
                        InternationalPriceDiscount = ServiceData.InternationalPriceDiscount,
                        BookingFile= Booking.BookingFile,
                        BookingVideo = Booking.BookingVideo

                    };

                    // 8. Add this booking to final result
                    Result.Add(BookingDTO);
                }

                // 9. Return all booking + user + provider information
                return Ok(Result);
            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }


        [Authorize(Policy = "RequireProviderRole")]
        [Route("sendbookinginfopro")]
        [HttpPost]
        public async Task<IActionResult> GetBookingInfoPro(
            [FromBody] UserEmailInfoModel obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }



                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

                // 2. Find current user
                //var ExistingUser = await Database.UserInfos
                //    .FirstOrDefaultAsync(x => x.Email == obj.Email);

                //if (ExistingUser == null)
                //{
                //    return StatusCode(502, "User not found.");
                //}

                // 3. Get all bookings of current user
                var BookingData = await Database.BookingInfos
                    .Where(x => x.ProviderNumber == currentUserNumber)
                    .OrderByDescending(x => x.CreatedAt)
                    .ToListAsync();

                // 4. Create final DTO list
                var Result = new List<SendBookingInfoUserDTO>();

                // 5. Process every booking
                foreach (var Booking in BookingData)
                {

                    // 6. Find user using usernumber
                    var UserData = await Database.UserInfos
                        .FirstOrDefaultAsync(
                            x => x.UserNumber == Booking.UserNumber
                        );

                    // If provider doesn't exist, skip this booking
                    if (UserData == null)
                    {
                        continue;
                    }


                    var ServiceData = await Database.ServiceInfos.FirstOrDefaultAsync(x => x.ServiceName.Trim().ToLower() == Booking.ServiceName.Trim().ToLower());

                    if (ServiceData == null)
                    {
                        return StatusCode(508, "No service registered is booked");
                    }

                    // 7. Attach user + provider + booking information
                    var BookingDTO = new SendBookingInfoUserDTO
                    {
                        //user information
                        UserAddress = UserData.Address,
                        UserPhoneNumber = UserData.PhoneNumber,
                        UserWhatsappPhoneNumber = UserData.WhatsappPhoneNumber,
                        UserNumber = UserData.UserNumber,
                        UserLatitude = UserData.Latitude,
                        UserLongitude = UserData.Longitude,

                        // Provider information
                        ProviderAddress = user.Address,
                        ProviderPhoneNumber = user.PhoneNumber,
                        ProviderWhatsappPhoneNumber = user.WhatsappPhoneNumber,
                        ProviderNumber = user.UserNumber,
                        ProviderLatitude = user.Latitude,
                        ProviderLongitude = user.Longitude,

                        // Booking information
                        BookId = Booking.BookId,
                        StartDate = Booking.StartDate,
                        EndDate = Booking.EndDate,

                        ProviderBookingDescription =
                            Booking.ProviderBookingDescription,

                        UserBookingDescription =
                            Booking.UserBookingDescription,

                        ServiceName = ServiceData.ServiceName,

                        ServiceId = ServiceData.ServiceId,

                        ProviderServiceId=Booking.ServiceId,

                        Distance = Booking.Distance,

                        UserEmail = UserData.Email,

                        ProviderEmail = user.Email,

                        ProviderApprovalStatus =
                            Booking.ProviderApprovalStatus,

                        UserApprovalStatus =
                            Booking.UserApprovalStatus,

                        ProviderTaskCompleteStatus =
                            Booking.ProviderTaskCompleteStatus,

                        UserTaskCompleteStatus =
                            Booking.UserTaskCompleteStatus,

                        AdvancePaymentAmount =
                            Booking.AdvancePaymentAmount,

                        CreatedAt = Booking.CreatedAt,

                        RequiredAdvancePayment = Booking.RequiredAdvancePayment,

                        RatingValueUser=Booking.RatingValueUser,

                        DomesticPrice = ServiceData.DomesticPrice,
                        InternationalPrice = ServiceData.InternationalPrice,
                        DomesticPriceDiscount = ServiceData.DomesticPriceDiscount,
                        InternationalPriceDiscount = ServiceData.InternationalPriceDiscount,
                        BookingFile = Booking.BookingFile,
                        BookingVideo = Booking.BookingVideo


                    };

                    // 8. Add this booking to final result
                    Result.Add(BookingDTO);
                }

                // 9. Return all booking + user + provider information
                return Ok(Result);
            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }

        [Authorize(Policy = "RequireProviderUserRole")]
        [Route("sendfilterbookinginfo")]
        [HttpPost]
        public async Task<IActionResult> GetBookingInfoUser([FromBody] BookIngIdDTO obj)
        {
            try
            {
                if (!ModelState.IsValid)
                    return StatusCode(501, "The provided data is not in correct format.");

                var claim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
                if (!int.TryParse(claim, out int currentUserNumber))
                    return Forbid();

                var caller = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);
                if (caller == null) return StatusCode(502, "User not found");
                if (caller.LoginAccess == false)
                    return StatusCode(506, "You have been blocked by System. Contact the KaamMitra community.");

                var Booking = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId);
                if (Booking == null)
                    return StatusCode(507, "No booking data available");

                // Only the customer or the provider of this booking may read it.
                if (Booking.UserNumber != currentUserNumber &&
                    Booking.ProviderNumber != currentUserNumber)
                    return Forbid();

                var customer = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == Booking.UserNumber);
                var provider = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == Booking.ProviderNumber);
                if (customer == null || provider == null)
                    return StatusCode(507, "Booking user or provider not found");

                var ServiceData = await Database.ServiceInfos
                    .FirstOrDefaultAsync(x => x.ServiceName == Booking.ServiceName);
                if (ServiceData == null)
                    return StatusCode(508, "No service registered is booked");

                var dto = new SendBookingInfoUserDTO
                {
                    // customer (from the booking, not from the caller)
                    UserAddress = customer.Address,
                    UserPhoneNumber = customer.PhoneNumber,
                    UserWhatsappPhoneNumber = customer.WhatsappPhoneNumber,
                    UserNumber = customer.UserNumber,
                    UserLatitude = customer.Latitude,
                    UserLongitude = customer.Longitude,
                    UserEmail = customer.Email,

                    // provider
                    ProviderAddress = provider.Address,
                    ProviderPhoneNumber = provider.PhoneNumber,
                    ProviderWhatsappPhoneNumber = provider.WhatsappPhoneNumber,
                    ProviderNumber = provider.UserNumber,
                    ProviderLatitude = provider.Latitude,
                    ProviderLongitude = provider.Longitude,
                    ProviderEmail = provider.Email,

                    // booking
                    BookId = Booking.BookId,
                    StartDate = Booking.StartDate,
                    EndDate = Booking.EndDate,
                    ProviderBookingDescription = Booking.ProviderBookingDescription,
                    UserBookingDescription = Booking.UserBookingDescription,
                    ServiceName = ServiceData.ServiceName,
                    ServiceId = ServiceData.ServiceId,
                    ProviderServiceId = Booking.ServiceId,
                    Distance = Booking.Distance,
                    ProviderApprovalStatus = Booking.ProviderApprovalStatus,
                    UserApprovalStatus = Booking.UserApprovalStatus,
                    ProviderTaskCompleteStatus = Booking.ProviderTaskCompleteStatus,
                    UserTaskCompleteStatus = Booking.UserTaskCompleteStatus,
                    AdvancePaymentAmount = Booking.AdvancePaymentAmount,
                    CreatedAt = Booking.CreatedAt,
                    RequiredAdvancePayment = Booking.RequiredAdvancePayment,
                    RatingValueUser = Booking.RatingValueUser,
                    DomesticPrice = ServiceData.DomesticPrice,
                    InternationalPrice = ServiceData.InternationalPrice,
                    DomesticPriceDiscount = ServiceData.DomesticPriceDiscount,
                    InternationalPriceDiscount = ServiceData.InternationalPriceDiscount,
                    BookingFile = Booking.BookingFile,
                    BookingVideo = Booking.BookingVideo
                };

                return Ok(new List<SendBookingInfoUserDTO> { dto }); // Flutter expects a list
            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }




        [Authorize(Policy = "RequireforAllRole")]
        [Route("sendnotification")]
        [HttpPost]
        public async Task<IActionResult> GetNotification([FromBody] UserEmailInfoModel obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                string? currentUserEmail =
    User.FindFirst(ClaimTypes.Email)?.Value;

                if (string.IsNullOrWhiteSpace(currentUserEmail))
                {
                    return Forbid();
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

       

                var Data = await Database.NotificationInfos
                    .Where(x => x.ReceiverNumber == currentUserNumber)
                    .OrderByDescending(x => x.Date)
                    .ToListAsync();
                return Ok(Data);

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }


        [Authorize(Policy = "RequireforAllRole")]
        [Route("sendnewnotification")]
        [HttpPost]
        public async Task<IActionResult> GetNewNotification([FromBody] UserEmailInfoModel obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                string? currentUserEmail =
    User.FindFirst(ClaimTypes.Email)?.Value;

                if (string.IsNullOrWhiteSpace(currentUserEmail))
                {
                    return Forbid();
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }


                var Data = await Database.NewNotificationInfos
                    .FirstOrDefaultAsync(x => x.ReceiverNumber == currentUserNumber);
                return Ok(Data);

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }



        [Authorize(Policy = "RequireforAllRole")]
        [Route("updatenewnotification")]
        [HttpPut]
        public async Task<IActionResult> UpdateNewNotification([FromBody] UserEmailInfoModel obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                string? currentUserEmail =
    User.FindFirst(ClaimTypes.Email)?.Value;

                if (string.IsNullOrWhiteSpace(currentUserEmail))
                {
                    return Forbid();
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

                var Data = await Database.NewNotificationInfos
                    .FirstOrDefaultAsync(x => x.ReceiverNumber == currentUserNumber);
                if (Data != null)
                {
                   
                        Data.Status = false;
                        await Database.SaveChangesAsync();
                        return Ok();
          
                }
                else 
                {



                    NewNotificationInfoModel data = new NewNotificationInfoModel
                    {
                        ReceiverNumber = currentUserNumber,
                        Status = false
                    };

                    await Database.NewNotificationInfos.AddAsync(data);
                    await Database.SaveChangesAsync();


                    return Ok();

                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }



        [Authorize(Policy = "RequireProviderRole")]
        [Route("updatedate")]
        [HttpPut]
        public async Task<IActionResult> UpdateDate([FromBody] UpdateDateBookingDTO obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

              

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.ProviderNumber == currentUserNumber);
                if (Data != null)
                {
                    Data.StartDate = DateTime.SpecifyKind(
        obj.StartDate,
        DateTimeKind.Utc
    );

                    Data.EndDate = DateTime.SpecifyKind(
                        obj.EndDate,
                        DateTimeKind.Utc
                    );
                    await Database.SaveChangesAsync();
                    return Ok();
                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(
       500,
       $"Error: {ex.Message} | Inner: {ex.InnerException?.Message}"
   );
            }
        }

        [Authorize(Policy = "RequireProviderRole")]
        [Route("updateadvanceamount")]
        [HttpPut]
        public async Task<IActionResult> UpdateAdvanceAmount([FromBody] UpdateAdvanceAmountDTO obj)
        {
            try
            {
                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

             

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.ProviderNumber == currentUserNumber);
                if (Data != null)
                {
                    if (Data.AdvancePaymentAmount>0)
                    {
                        return StatusCode(504,"You have already change advance amount value.");
                    }

                    Data.AdvancePaymentAmount = obj.AdvancePaymentAmount;
                    Data.RequiredAdvancePayment = true;
                    await Database.SaveChangesAsync();
                    return Ok();

                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }

        [Authorize(Policy = "RequireProviderRole")]
        [Route("updateproviderapprovalstatus")]
        [HttpPut]
        public async Task<IActionResult> UpdateProviderApprovalStatus([FromBody] UpdateProviderApprovalStatusDTO obj)
        {
            try
            {
                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

         

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.ProviderNumber == currentUserNumber);
                if (Data != null)
                {
                    if (Data.ProviderApprovalStatus == false)
                    {
                        Data.ProviderApprovalStatus = true;
                        await Database.SaveChangesAsync();
                        return Ok();
                    }
                    else 
                    {
                        Data.ProviderApprovalStatus = false;
                        await Database.SaveChangesAsync();
                        return Ok();
                    }
                
                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }


        [Authorize(Policy = "RequireProviderRole")]
        [Route("updateproviderdescp")]
        [HttpPut]
        public async Task<IActionResult> UpdateProviderDescription([FromBody] DescriptionBookingDTO obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

               

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.ProviderNumber == currentUserNumber);
                if (Data != null)
                {

                    Data.ProviderBookingDescription = obj.UserBookingDescription;
                    await Database.SaveChangesAsync();
                    return Ok();
                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }

        [Authorize(Policy = "RequireUserRole")]
        [Route("updateuserrating")]
        [HttpPut]
        public async Task<IActionResult> UpdateUserRating([FromBody] RatingInfoModel obj)
        {
            try
            {

                var userNumberClaim =
      User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }

           
                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

        
                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.UserNumber == currentUserNumber);

                if (Data != null)
                {
                    var RatingData = await Database.RatingInfos.FirstOrDefaultAsync(x=>x.BookId==obj.BookId);

                    if (RatingData != null)
                    {
                        if (RatingData.RatingValue>=1 && RatingData.RatingValue<=1)
                        {
                            return StatusCode(507, "Rating value already updated");
                        }

                    }

           
                    if (Data.RatingValueUser>=1 && Data.RatingValueUser<=10)
                    {
                        return StatusCode(507, "Rating value already updated");
                    }


                    Data.RatingValueUser = obj.RatingValue;

                    var InsertRatingData = new RatingInfoModel
                    {
                        RatingReceiverNumber = Data.ProviderNumber,
                        RatingGiverNumber = currentUserNumber,
                        RatingValue = obj.RatingValue,
                        CreatedAt = DateTime.UtcNow,

                        ServiceName = obj.ServiceName,

                        BookId = obj.BookId
                    };

                    await Database.RatingInfos.AddAsync(InsertRatingData);
                    await Database.SaveChangesAsync();
                    return Ok();

                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }




        [Authorize(Policy = "RequireUserRole")]
        [Route("updateuserapprovalstatus")]
        [HttpPut]
        public async Task<IActionResult> UpdateUserApprovalStatus([FromBody] UpdateProviderApprovalStatusDTO obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

              

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.UserNumber ==currentUserNumber);
                if (Data != null)
                {
                    if (Data.UserApprovalStatus == false)
                    {
                        Data.UserApprovalStatus = true;
                        await Database.SaveChangesAsync();
                        return Ok();
                    }
                    else
                    {
                        Data.UserApprovalStatus = false;
                        await Database.SaveChangesAsync();
                        return Ok();
                    }

                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }


        [Authorize(Policy = "RequireUserRole")]
        [Route("userupdatetaskcompletestatus")]
        [HttpPut]
        public async Task<IActionResult> UserUpdateTaskCompleteStatus([FromBody] UpdateProviderApprovalStatusDTO obj)
        {
            try
            {

                var userNumberClaim =
 User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // 1. Validate model
                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "The provided data is not in correct format."
                    );
                }

           

                var Data = await Database.BookingInfos
                    .FirstOrDefaultAsync(x => x.BookId == obj.BookId && x.UserNumber == currentUserNumber);

                if (Data != null)
                {
                    if (Data.UserTaskCompleteStatus == false)
                    {
                        Data.UserTaskCompleteStatus= true;
                        await Database.SaveChangesAsync();
                        return Ok();

                    }
                    else
                    {
                        Data.UserTaskCompleteStatus = false;
                        await Database.SaveChangesAsync();
                        return Ok();
                    }
                }
                else
                {
                    return StatusCode(503, "No booking data present of current user wmail.");
                }

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }

        [Authorize(Policy = "RequireUserRole")]
        [HttpPost]
        [Route("uploadadvancepaymentphoto")]
        [RequestSizeLimit(100 * 1024 * 1024)]
        [RequestFormLimits(MultipartBodyLengthLimit = 100 * 1024 * 1024)]
        public async Task<IActionResult> UploadAdvancePaymentPhoto(
      [FromForm] AdvancePaymentInfoModelDTO obj)
        {
            string? physicalPhotoPath = null;

            try
            {

                var userNumberClaim =
User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return StatusCode(404);
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(404, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(404, "You have been blocked by System.Contact to KaamMitra community.");
                }
               
                // 1. Validate ModelState
          

                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        400,
                        "Data are not in correct format."
                    );
                }

                // 2. Validate BookId
       

                if (obj.BookId <= 0)
                {
                    return StatusCode(
                        400,
                        "BookId is required."
                    );
                }

                // 3. Validate Payment Photo
   

                if (obj.PaymentPhoto == null ||
                    obj.PaymentPhoto.Length == 0)
                {
                    return StatusCode(
                        400,
                        "Payment photo is required."
                    );
                }

                // 4. Check booking
    

                var bookingData =
                    await Database.BookingInfos
                        .FirstOrDefaultAsync(
                            x => x.BookId == obj.BookId
                        );

                if (bookingData == null)
                {
                    return StatusCode(
                        404,
                        "No booking available with that BookId."
                    );
                }

  
                // 5. Check if old advance payment photo already exists
      

                var oldPaymentData =
                    await Database.AdvancePaymentInfos
                        .FirstOrDefaultAsync(
                            x => x.BookId == obj.BookId
                        );

        
                // 6. Main folder
   

                const string paymentFolder =
                    "uploads/advance-payment";

                // 7. Get wwwroot
        

                var webRootPath =
                    _environment.WebRootPath;

                if (string.IsNullOrWhiteSpace(webRootPath))
                {
                    return StatusCode(
                        500,
                        "Server wwwroot folder is not configured."
                    );
                }

        
                // 8. Physical folder
      

                var physicalPaymentFolderPath =
                    Path.Combine(
                        webRootPath,
                        paymentFolder.Replace(
                            '/',
                            Path.DirectorySeparatorChar
                        )
                    );

                // =========================================================
                // 9. Create folder
                // =========================================================

                if (!Directory.Exists(
                        physicalPaymentFolderPath))
                {
                    Directory.CreateDirectory(
                        physicalPaymentFolderPath
                    );
                }

                // =========================================================
                // 10. Get extension
                // =========================================================

                var photoExtension =
                    Path.GetExtension(
                        obj.PaymentPhoto.FileName
                    )
                    .TrimStart('.')
                    .ToLowerInvariant();

                // =========================================================
                // 11. Validate extension
                // =========================================================

                var allowedPhotoExtensions =
                    new HashSet<string>(
                        StringComparer.OrdinalIgnoreCase)
                    {
                "jpg",
                "jpeg",
                "png"
                    };

                if (!allowedPhotoExtensions.Contains(
                        photoExtension))
                {
                    return StatusCode(
                        400,
                        "Invalid photo format. Only JPG, JPEG and PNG are allowed."
                    );
                }

                // =========================================================
                // 12. Generate unique filename for NEW photo
                // =========================================================

                var photoFileName =
                    $"{Guid.NewGuid():N}.{photoExtension}";

                // =========================================================
                // 13. Physical NEW photo path
                // =========================================================

                physicalPhotoPath =
                    Path.Combine(
                        physicalPaymentFolderPath,
                        photoFileName
                    );

                // =========================================================
                // 14. Save NEW photo
                // =========================================================

                await using (
                    var photoStream =
                        new FileStream(
                            physicalPhotoPath,
                            FileMode.CreateNew,
                            FileAccess.Write,
                            FileShare.None))
                {
                    await obj.PaymentPhoto
                        .CopyToAsync(photoStream);
                }

                // =========================================================
                // 15. Database path for NEW photo
                // =========================================================

                var relativePhotoPath =
                    $"/{paymentFolder}/{photoFileName}";

                // =========================================================
                // 16. Create NEW database entity
                // =========================================================

                var paymentData =
                    new AdvancePaymentInfoModel
                    {
                        PaymentPhoto =
                            relativePhotoPath,

                        BookId =
                            obj.BookId
                    };

                // =========================================================
                // 17. ADD NEW entity
                // =========================================================

                await Database
                    .AdvancePaymentInfos
                    .AddAsync(paymentData);

                // =========================================================
                // 18. Save NEW database record
                // =========================================================

                try
                {
                    await Database.SaveChangesAsync();
                }
                catch
                {
                    // -----------------------------------------------------
                    // Database save failed.
                    // Delete NEW uploaded photo.
                    // Keep OLD photo and OLD database record untouched.
                    // -----------------------------------------------------

                    try
                    {
                        if (!string.IsNullOrWhiteSpace(
                                physicalPhotoPath) &&
                            System.IO.File.Exists(
                                physicalPhotoPath))
                        {
                            System.IO.File.Delete(
                                physicalPhotoPath
                            );
                        }
                    }
                    catch
                    {
                        // Ignore cleanup failure.
                    }

                    throw;
                }

                // =========================================================
                // 19. NEW photo/database record successfully created
                // =========================================================

                // Now it is safe to remove the OLD photo and OLD record.

                if (oldPaymentData != null)
                {
                    // =====================================================
                    // 19.1 Get OLD physical photo path
                    // =====================================================

                    if (!string.IsNullOrWhiteSpace(
                            oldPaymentData.PaymentPhoto))
                    {
                        var oldPhotoRelativePath =
                            oldPaymentData.PaymentPhoto
                                .TrimStart('/')
                                .Replace(
                                    '/',
                                    Path.DirectorySeparatorChar
                                );

                        var oldPhysicalPhotoPath =
                            Path.Combine(
                                webRootPath,
                                oldPhotoRelativePath
                            );

                        // =================================================
                        // 19.2 Delete OLD physical photo
                        // =================================================

                        try
                        {
                            if (System.IO.File.Exists(
                                    oldPhysicalPhotoPath))
                            {
                                System.IO.File.Delete(
                                    oldPhysicalPhotoPath
                                );
                            }
                        }
                        catch
                        {
                            // Ignore old file cleanup failure.
                        }
                    }

                    // =====================================================
                    // 19.3 Delete OLD database record
                    // =====================================================

                    Database
                        .AdvancePaymentInfos
                        .Remove(oldPaymentData);

                    await Database.SaveChangesAsync();
                }

                // =========================================================
                // 20. Success
                // =========================================================

                if (oldPaymentData != null)
                {
                    return StatusCode(
                        200,
                        "Advance payment photo updated successfully."
                    );
                }

                return StatusCode(
                    200,
                    "Advance payment photo uploaded successfully."
                );
            }
            catch (Exception ex)
            {
                // =========================================================
                // 21. Cleanup NEW photo if unexpected error occurs
                // =========================================================

                try
                {
                    if (!string.IsNullOrWhiteSpace(
                            physicalPhotoPath) &&
                        System.IO.File.Exists(
                            physicalPhotoPath))
                    {
                        System.IO.File.Delete(
                            physicalPhotoPath
                        );
                    }
                }
                catch
                {
                    // Ignore cleanup failure.
                }

                // =========================================================
                // 22. Server error
                // =========================================================

                return StatusCode(
                    500,
                    $"An error occurred while uploading advance payment photo: {ex.Message}"
                );
            }
        }


        [Authorize(Policy = "RequireProviderUserRole")]
        [HttpPost]
        [Route("getadvancepaymentphoto")]
        public async Task<IActionResult> GetAdvancePaymentPhoto(
            [FromBody] BookIngIdDTO obj)
        {
            try
            {

                var userNumberClaim =
User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return StatusCode(502);
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(502, "You have been blocked by System.Contact to KaamMitra community.");
                }
                // =========================================================
                // 1. Validate ModelState
                // =========================================================

                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "Data are not in correct format."
                    );
                }

       
                var Data = await Database.AdvancePaymentInfos.FirstOrDefaultAsync(x => x.BookId == obj.BookId);
                if (Data != null)
                {

                    return Ok(Data);
                }
                else {
                    return StatusCode(503,"No booking data available.");
                }
              

            }
            catch (Exception ex)
            {
                return StatusCode(
                    500,
                    $"An error occurred while getting service photos: {ex.Message}"
                );
            }
        }


        [Authorize(Policy = "RequireProviderUserRole")]
        [HttpPost]
        [Route("getadvanceqrphoto")]
        public async Task<IActionResult> GetAdvanceQRPhoto(
          [FromBody] UserNumberDTO obj)
        {
            try
            {

                var userNumberClaim =
User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                // =========================================================
                // 1. Validate ModelState
                // =========================================================

                if (!ModelState.IsValid)
                {
                    return StatusCode(
                        501,
                        "Data are not in correct format."
                    );
                }

          

                var Data = await Database.AdvancePaymentQrInfos.FirstOrDefaultAsync(x => x.ProviderNumber == obj.UserNumber);

                if (Data != null)
                {

                    return Ok(Data);
                }
                else
                {
                    return StatusCode(503, "No QR data available.");
                }


            }
            catch (Exception ex)
            {
                return StatusCode(
                    500,
                    $"An error occurred while getting service photos: {ex.Message}"
                );
            }
        }



        [Authorize(Policy = "RequireProviderRole")]
        [HttpPost]
        [RequestSizeLimit(52428800)]
        [RequestFormLimits(MultipartBodyLengthLimit = 52428800)]
        [Route("addtaskcompletepayment")]
        public async Task<IActionResult> AddTaskCompletePayment(
            [FromForm] ProTaskCompPayDTO obj)
        {
            string? newPhysicalPath = null;
            bool databaseSaved = false;

            try
            {
                // =========================================================
                // 1. Validate provider from JWT
                // =========================================================

                var userNumberClaim =
                    User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(
                        userNumberClaim,
                        out int currentProviderNumber))
                {
                    return StatusCode(401, "Invalid provider JWT.");
                }

                // =========================================================
                // 2. Validate ModelState
                // =========================================================

                if (!ModelState.IsValid)
                {
                    return StatusCode(400, "Data are not in correct format.");
                }

                // =========================================================
                // 3. Validate payment amount
                // =========================================================

                if (double.IsNaN(obj.PaymentAmount) ||
                    double.IsInfinity(obj.PaymentAmount) ||
                    obj.PaymentAmount < 0)
                {
                    return StatusCode(527, "Payment amount must be valid.");
                }

                // =========================================================
                // 4. Validate payment method
                // =========================================================

                if (string.IsNullOrWhiteSpace(obj.PaymentMethod))
                {
                    return StatusCode(400, "Payment method is required.");
                }

                string paymentMethod = obj.PaymentMethod.Trim();

                string folderName;

                if (paymentMethod.Equals(
                        "Domestic",
                        StringComparison.OrdinalIgnoreCase))
                {
                    paymentMethod = "Domestic";
                    folderName = "domestic";
                }
                else if (paymentMethod.Equals(
                             "International",
                             StringComparison.OrdinalIgnoreCase))
                {
                    paymentMethod = "International";
                    folderName = "international";
                }
                else
                {
                    return StatusCode(
                        400,
                        "Payment method must be Domestic or International.");
                }

                // =========================================================
                // 5. Validate payment photo
                // =========================================================

                if (obj.PaymentPhoto == null ||
                    obj.PaymentPhoto.Length == 0)
                {
                    return StatusCode(400, "Payment photo is required.");
                }

                const long maxPhotoSize = 50 * 1024 * 1024;

                if (obj.PaymentPhoto.Length > maxPhotoSize)
                {
                    return StatusCode(
                        400,
                        "Payment photo cannot exceed 50 MB.");
                }

                var extension = Path.GetExtension(
                        obj.PaymentPhoto.FileName)
                    .TrimStart('.')
                    .ToLowerInvariant();

                var allowedExtensions = new HashSet<string>(
                    StringComparer.OrdinalIgnoreCase)
        {
            "jpg",
            "jpeg",
            "png"
        };

                if (!allowedExtensions.Contains(extension))
                {
                    return StatusCode(
                        400,
                        "Invalid photo format. Only JPG, JPEG and PNG are allowed.");
                }

                // =========================================================
                // 6. Find booking belonging to this provider
                // =========================================================

                var booking = await Database.BookingInfos
                    .FirstOrDefaultAsync(x =>
                        x.BookId == obj.BookId &&
                        x.ProviderNumber == currentProviderNumber);

                if (booking == null)
                {
                    return StatusCode(
                        404,
                        "Booking not found for this provider.");
                }

                // =========================================================
                // 7. Find service associated with this booking
                // =========================================================

                var service = await Database.ServiceInfos
                    .FirstOrDefaultAsync(x =>
                        x.ServiceName.Trim().ToLower() == booking.ServiceName.Trim().ToLower());

                if (service == null)
                {
                    return StatusCode(
                        529,
                        "Service not found for this booking.");
                }

                // =========================================================
                // 8. Calculate expected amount from database
                // =========================================================

                double servicePrice;
                double discountPercent;

                if (paymentMethod == "Domestic")
                {
                    servicePrice = service.DomesticPrice;
                    discountPercent = service.DomesticPriceDiscount;
                }
                else
                {
                    servicePrice = service.InternationalPrice;
                    discountPercent = service.InternationalPriceDiscount;
                }

                if (double.IsNaN(servicePrice) ||
                    double.IsInfinity(servicePrice) ||
                    servicePrice < 0 ||
                    double.IsNaN(discountPercent) ||
                    double.IsInfinity(discountPercent) ||
                    discountPercent < 0 ||
                    discountPercent > 100)
                {
                    return StatusCode(
                        500,
                        "Invalid service pricing configuration.");
                }

                double calculatedPaymentAmount = Math.Round(
                    servicePrice -
                    (servicePrice * discountPercent / 100),
                    2,
                    MidpointRounding.AwayFromZero);

                // =========================================================
                // 9. Compare Flutter amount with backend amount
                // =========================================================

                if (Math.Abs(
                        obj.PaymentAmount - calculatedPaymentAmount) > 1)
                {
                    Console.WriteLine(
                        $"PAYMENT AMOUNT MISMATCH! Provider: {currentProviderNumber}, " +
                        $"Booking: {obj.BookId}, Submitted: {obj.PaymentAmount}, " +
                        $"Expected: {calculatedPaymentAmount}");

                    return StatusCode(528, "Amount mismatch.");
                }

                // Always save the backend-calculated amount.
                double finalPaymentAmount = calculatedPaymentAmount;

                // =========================================================
                // 10. Check provider exists and login access
                // =========================================================

                var provider = await Database.UserInfos
                    .FirstOrDefaultAsync(
                        x => x.UserNumber == currentProviderNumber);

                if (provider == null)
                {
                    return StatusCode(404, "Provider not found.");
                }

                if (provider.LoginAccess == false)
                {
                    return StatusCode(
                        506,
                        "You have been blocked by System. Contact KaamMitra community.");
                }

                // =========================================================
                // 11. Find existing payment for this booking
                // =========================================================

                var existingPayment =
                    await Database.ProTaskCompletePaymentInfos
                        .FirstOrDefaultAsync(
                            x => x.BookId == obj.BookId);

                // =========================================================
                // 12. wwwroot and payment folder
                // =========================================================

                var webRootPath = _environment.WebRootPath;

                if (string.IsNullOrWhiteSpace(webRootPath))
                {
                    return StatusCode(
                        500,
                        "Server wwwroot folder is not configured.");
                }

                const string mainFolder =
                    "uploads/provider-task-complete-payment";

                var paymentFolder = Path.Combine(
                    webRootPath,
                    mainFolder,
                    folderName);

                if (!Directory.Exists(paymentFolder))
                {
                    Directory.CreateDirectory(paymentFolder);
                }

                // =========================================================
                // 13. Save new photo
                // =========================================================

                var fileName = $"{Guid.NewGuid():N}.{extension}";

                newPhysicalPath = Path.Combine(
                    paymentFolder,
                    fileName);

                await using (var fileStream = new FileStream(
                    newPhysicalPath,
                    FileMode.CreateNew,
                    FileAccess.Write,
                    FileShare.None))
                {
                    await obj.PaymentPhoto.CopyToAsync(fileStream);
                }

                string newRelativePath =
                    $"/{mainFolder}/{folderName}/{fileName}";

                // =========================================================
                // 14. Update existing payment or create a new one
                // =========================================================

                string? oldRelativePath = null;

                if (existingPayment != null)
                {
                    oldRelativePath = existingPayment.PaymentPhoto;
                    existingPayment.PaymentAmount = finalPaymentAmount;
                    existingPayment.PaymentDate = DateTime.UtcNow;
                    existingPayment.PaymentMethod = paymentMethod;
                    existingPayment.PaymentPhoto = newRelativePath;
                    existingPayment.Status = existingPayment.Status;
                    await Database.SaveChangesAsync();

                    databaseSaved = true;

                    //Console.WriteLine(
                    //    "Existing task-complete payment updated.");
                }
                else
                {
                    var newPayment = new ProTaskCompletePaymentInfos
                    {
                        PaymentAmount = finalPaymentAmount,
                        PaymentDate = DateTime.UtcNow,
                        BookId = obj.BookId,
                        PaymentMethod = paymentMethod,
                        PaymentPhoto = newRelativePath,
                        Status= false
                    };

                    await Database.ProTaskCompletePaymentInfos
                        .AddAsync(newPayment);

                    await Database.SaveChangesAsync();

                    databaseSaved = true;

                    Console.WriteLine(
                        "New task-complete payment added.");
                }

                // =========================================================
                // 15. Delete old physical photo after database save
                // =========================================================

                if (!string.IsNullOrWhiteSpace(oldRelativePath))
                {
                    try
                    {
                        var cleanOldPath = oldRelativePath
                            .TrimStart('/', '\\')
                            .Replace('/', Path.DirectorySeparatorChar)
                            .Replace('\\', Path.DirectorySeparatorChar);

                        var oldPhysicalPath = Path.GetFullPath(
                            Path.Combine(webRootPath, cleanOldPath));

                        var uploadsRoot = Path.GetFullPath(
                            Path.Combine(webRootPath, "uploads"));

                        var uploadsRootWithSeparator =
                            uploadsRoot.TrimEnd(
                                Path.DirectorySeparatorChar)
                            + Path.DirectorySeparatorChar;

                        if (!oldPhysicalPath.StartsWith(
                                uploadsRootWithSeparator,
                                StringComparison.OrdinalIgnoreCase))
                        {
                            Console.WriteLine(
                                "Old photo path is outside the uploads folder. Skipping deletion.");
                        }
                        else if (System.IO.File.Exists(oldPhysicalPath))
                        {
                            System.IO.File.Delete(oldPhysicalPath);

                            Console.WriteLine("Old payment photo deleted.");
                        }
                        else
                        {
                            Console.WriteLine(
                                "Old payment photo does not exist.");
                        }
                    }
                    catch (Exception fileEx)
                    {
                        Console.WriteLine(
                            $"Old photo deletion error: {fileEx.Message}");
                    }
                }

                // =========================================================
                // 16. Success
                // =========================================================

                return Ok(
                    existingPayment != null
                        ? "Task-complete payment updated successfully."
                        : "Task-complete payment added successfully.");
            }
            catch (Exception ex)
            {
                if (!databaseSaved &&
                    !string.IsNullOrWhiteSpace(newPhysicalPath))
                {
                    try
                    {
                        if (System.IO.File.Exists(newPhysicalPath))
                        {
                            System.IO.File.Delete(newPhysicalPath);

                            Console.WriteLine(
                                "New photo deleted after failed operation.");
                        }
                    }
                    catch (Exception cleanupEx)
                    {
                        Console.WriteLine(
                            $"New photo cleanup error: {cleanupEx.Message}");
                    }
                }

                return StatusCode(
                    500,
                    $"An error occurred while saving task-complete payment: {ex.Message}");
            }
        }



[Authorize(Policy = "RequireProviderRole")]
[HttpGet]
[Route("getprovidertaskcompletepayments")]
public async Task<IActionResult> GetProviderTaskCompletePayments()
        {
            try
            {
                if (!ModelState.IsValid)
                    return StatusCode(400, "Data are not in correct format.");

                // Get current provider UserNumber / ProviderNumber from JWT
                var userNumberClaim =
                    User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentProviderNumber))
                    return Forbid();

                Console.WriteLine(
                    $"Current Provider Number: {currentProviderNumber}"
                );

                // Check provider user
                var providerUser = await Database.UserInfos
                    .FirstOrDefaultAsync(
                        x => x.UserNumber == currentProviderNumber
                    );

                if (providerUser == null)
                    return StatusCode(404, "Provider user not found.");

                // Check login access
                if (providerUser.LoginAccess == false)
                {
                    return StatusCode(
                        506,
                        "You have been blocked by System. Contact KaamMitra community."
                    );
                }

                // Get payments whose BookId belongs
                // to a booking of the current provider.
                var paymentList = await Database.ProTaskCompletePaymentInfos
                    .Where(payment =>
                        Database.BookingInfos.Any(booking =>
                            booking.BookId == payment.BookId &&
                            booking.ProviderNumber == currentProviderNumber
                        )
                    )
                    .ToListAsync();

                if (paymentList == null || paymentList.Count == 0)
                {
                    return StatusCode(
                        404,
                        "No task complete payment information is present for this provider."
                    );
                }

                Console.WriteLine(
                    $"Provider task complete payments found: {paymentList.Count}"
                );

                return Ok(paymentList);
            }
            catch (Exception ex)
            {
                Console.WriteLine(
                    $"Error while getting provider task complete payments: {ex}"
                );

                return StatusCode(
                    500,
                    $"An error occurred while getting provider task complete payment information: {ex.Message}"
                );
            }
        }


        [HttpPost("adminaddnot")]
        [Authorize(Policy = "RequireProviderRole")]
        public async Task<IActionResult> AdminAddNotification(
    [FromBody] MessageDTO model)
        {
            try
            {
           

                var ProviderEmail = User.FindFirst(System.Security.Claims.ClaimTypes.Email)?.Value;

            

                if (string.IsNullOrWhiteSpace(ProviderEmail))
                {
                    return StatusCode(401, new
                    {
                        message = "Provider email not found in JWT."
                    });
                }


                // =========================================================
                // 2. VERIFY PROVIDER
                // =========================================================

                var Provider = await Database.UserInfos
                    .FirstOrDefaultAsync(x =>
                        x.Email == ProviderEmail &&
                        x.Role == "provider");

                if (Provider == null)
                {
                    

                    return StatusCode(403, new
                    {
                        message = "Provider not found."
                    });
                }

        


                // =========================================================
                // 3. VALIDATE MODEL
                // =========================================================

                if (model == null)
                {
                    return StatusCode(400, new
                    {
                        message = "Notification data is required."
                    });
                }

                if (string.IsNullOrWhiteSpace(model.Message))
                {
                    return StatusCode(400, new
                    {
                        message = "Message is required."
                    });
                }


                // =========================================================
                // 4. GET ALL ADMIN USERS WHO HAVE LOGIN ACCESS
                // =========================================================

                var AdminList = await Database.UserInfos
                    .Where(x =>
                        x.Role == "admin" &&
                        x.LoginAccess == true)
                    .ToListAsync();

        

                if (AdminList.Count == 0)
                {
                    return StatusCode(404, new
                    {
                        message = "No active admin found."
                    });
                }


                // =========================================================
                // 5. CREATE NOTIFICATIONS
                // =========================================================

                // =========================================================
                // 5. CREATE NOTIFICATIONS
                // =========================================================

                foreach (var Admin in AdminList)
                {
                    // -----------------------------------------------------
                    // NotificationInfoModel
                    // Always add a new notification
                    // -----------------------------------------------------

                    var Notification = new NotificationInfoModel
                    {
                        ReceiverNumber = Admin.UserNumber,
                        Message = model.Message.Trim(),
                        Date = DateTime.UtcNow
                    };

                    await Database.NotificationInfos.AddAsync(Notification);


                    // -----------------------------------------------------
                    // NewNotificationInfoModel
                    // If admin already exists -> update Status = true
                    // If admin does not exist -> add new row
                    // -----------------------------------------------------

                    var ExistingNewNotification =
                        await Database.NewNotificationInfos
                            .FirstOrDefaultAsync(x =>
                                x.ReceiverNumber == Admin.UserNumber);

                    if (ExistingNewNotification != null)
                    {
                        // Admin already has a notification status row
                        ExistingNewNotification.Status = true;

                        Database.NewNotificationInfos.Update(
                            ExistingNewNotification);
                    }
                    else
                    {
                        // Admin does not have a notification status row
                        var NewNotification = new NewNotificationInfoModel
                        {
                            ReceiverNumber = Admin.UserNumber,
                            Status = true
                        };

                        await Database.NewNotificationInfos.AddAsync(
                            NewNotification);
                    }
                }


                // =========================================================
                // 6. SAVE DATABASE
                // =========================================================

                await Database.SaveChangesAsync();



                return StatusCode(200, new
                {
                    message = "Notification sent successfully to all active admins."
                });
            }
            catch (Exception ex)
            {
       

                return StatusCode(500, new
                {
                    message = "Something went wrong while adding notification.",
                    error = ex.Message
                });
            }
        }


        [Authorize(Policy = "RequireProviderRole")]
        [Route("adminaddnewnotification")]
        [HttpPut]
        public async Task<IActionResult> AdminAddNewNotification()
        {
            try
            {

                var userNumberClaim =
User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

                if (!int.TryParse(userNumberClaim, out int currentUserNumber))
                {
                    return Forbid();
                }


                var user = await Database.UserInfos
                    .FirstOrDefaultAsync(x => x.UserNumber == currentUserNumber);

                if (user == null)
                {

                    return StatusCode(502, "User not found");
                }


                if (user.LoginAccess == false)
                {
                    return StatusCode(506, "You have been blocked by System.Contact to KaamMitra community.");
                }

                var Admin_Data = await Database.UserInfos.Where(x=>x.Role=="admin" && x.LoginAccess==true).ToListAsync();

                if (Admin_Data.Count<=0) 
                {
                    return StatusCode(510, "No active admins found.");
                }

            

                foreach (var admin in Admin_Data) 
                {

                    var Data = new NewNotificationInfoModel
                    {
                        ReceiverNumber = admin.UserNumber,
                        Status = true
                    };


                    var InsertData = await Database.NewNotificationInfos.FirstOrDefaultAsync(x => x.ReceiverNumber == admin.UserNumber);


                    if (InsertData != null)
                    {
                        InsertData.Status = true;
                        await Database.SaveChangesAsync();
                        return Ok("New notification updated.");
                    }
                    else
                    {

                        await Database.NewNotificationInfos.AddAsync(Data);
                        await Database.SaveChangesAsync();
                        return Ok("Insert data success in new notification info table");
                    }


                }

                return StatusCode(500, "Admin New notification add fail.");

            }
            catch (Exception ex)
            {
                return StatusCode(500, ex.Message);
            }
        }





















    }
}
